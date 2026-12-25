-- ============================================================================
-- Migration 0004: Triggers, Security Definer RPCs & Spatial Discovery (v3.0)
-- ============================================================================

-- ── 1. Profile Lifecycle & Security Guards ──────────────────────────────────
CREATE OR REPLACE FUNCTION public.trigger_enforce_profile_defaults()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.role = 'customer' THEN
    NEW.approval_status := 'approved';
  ELSE
    NEW.approval_status := 'pending';
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE TRIGGER trg_enforce_profile_defaults
BEFORE INSERT ON public.profiles
FOR EACH ROW EXECUTE FUNCTION public.trigger_enforce_profile_defaults();

-- Auto-create profile row when auth.users signs up (defaults to customer)
CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, role, full_name, phone)
  VALUES (
    NEW.id,
    'customer',
    COALESCE(NEW.raw_user_meta_data->>'full_name', ''),
    NEW.phone
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE TRIGGER trg_on_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.handle_new_auth_user();

-- ── 2. Refund Auto-Creation Trigger ─────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.trigger_auto_create_refund()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.status IN ('rejected', 'cancelled', 'no_rider_found')
     AND OLD.status NOT IN ('rejected', 'cancelled', 'no_rider_found')
     AND NEW.payment_status = 'paid' THEN
    INSERT INTO public.refunds (order_id, payment_id, amount_kobo, reason, status)
    VALUES (
      NEW.id,
      (SELECT id FROM public.payments WHERE order_id = NEW.id LIMIT 1),
      NEW.total_kobo,
      COALESCE(NEW.cancellation_reason, 'Order rejected/cancelled by system'),
      'pending'
    );
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE TRIGGER trg_auto_create_refund
AFTER UPDATE OF status ON public.orders
FOR EACH ROW EXECUTE FUNCTION public.trigger_auto_create_refund();

-- ── 3. Order Status Audit Trigger ───────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.trigger_log_order_status_event()
RETURNS TRIGGER AS $$
DECLARE
  v_role public.actor_role;
  v_actor_id uuid;
BEGIN
  IF OLD.status IS DISTINCT FROM NEW.status THEN
    v_actor_id := auth.uid();
    IF v_actor_id IS NULL THEN
      v_role := 'system'::public.actor_role;
    ELSE
      SELECT role::text::public.actor_role INTO v_role
      FROM public.profiles
      WHERE id = v_actor_id;

      IF v_role IS NULL THEN
        v_role := 'system'::public.actor_role;
      END IF;
    END IF;

    INSERT INTO public.order_status_events (
      order_id, previous_status, new_status, actor_id, actor_role, notes
    )
    VALUES (
      NEW.id, OLD.status, NEW.status, v_actor_id, v_role, NEW.cancellation_reason
    );
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE TRIGGER trg_log_order_status_event
AFTER UPDATE OF status ON public.orders
FOR EACH ROW EXECUTE FUNCTION public.trigger_log_order_status_event();

-- ── 4. Security Definer Order & Courier Stored Procedures ───────────────────

-- 4.1 Customer PIN lookup (only owner customer, decrypted via Vault or config)
CREATE OR REPLACE FUNCTION public.get_customer_order_pin(p_order_id uuid)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_customer_id uuid;
  v_encrypted bytea;
  v_key text;
BEGIN
  SELECT o.customer_id, s.encrypted_pin
  INTO v_customer_id, v_encrypted
  FROM public.orders o
  JOIN public.order_delivery_secrets s ON s.order_id = o.id
  WHERE o.id = p_order_id;

  IF v_customer_id IS NULL THEN
    RAISE EXCEPTION 'Order PIN not found';
  END IF;

  IF v_customer_id <> auth.uid() AND NOT public.is_admin() THEN
    RAISE EXCEPTION 'Unauthorized';
  END IF;

  SELECT decrypted_secret INTO v_key
  FROM vault.decrypted_secrets
  WHERE name = 'delivery_pin_key'
  LIMIT 1;

  v_key := COALESCE(v_key, current_setting('app.delivery_pin_key', true), 'dev_fallback_pin_key_change_in_prod');
  RETURN pgp_sym_decrypt(v_encrypted, v_key);
END;
$$;

-- 4.2 Rider claims order (decoupled from order.status)
CREATE OR REPLACE FUNCTION public.claim_order(p_order_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_order public.orders%ROWTYPE;
  v_rider public.riders%ROWTYPE;
  v_approval public.approval_status;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Unauthenticated';
  END IF;

  SELECT p.approval_status INTO v_approval
  FROM public.profiles p
  WHERE p.id = v_uid AND p.role = 'rider' AND p.is_active = true;

  IF v_approval IS DISTINCT FROM 'approved' THEN
    RAISE EXCEPTION 'Rider account is not approved';
  END IF;

  SELECT * INTO v_rider FROM public.riders WHERE id = v_uid FOR UPDATE;
  IF NOT FOUND OR NOT v_rider.is_online OR NOT v_rider.is_active THEN
    RAISE EXCEPTION 'Rider must be online and active';
  END IF;

  IF v_rider.current_order_id IS NOT NULL THEN
    RAISE EXCEPTION 'Rider already has an active delivery';
  END IF;

  SELECT * INTO v_order FROM public.orders WHERE id = p_order_id FOR UPDATE NOWAIT;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Order not found';
  END IF;

  IF v_order.status NOT IN ('accepted', 'preparing', 'ready_for_pickup') THEN
    RAISE EXCEPTION 'Order cannot be claimed in status %', v_order.status;
  END IF;

  IF v_order.rider_id IS NOT NULL THEN
    RAISE EXCEPTION 'Order already claimed by another courier';
  END IF;

  UPDATE public.orders SET rider_id = v_uid WHERE id = p_order_id;
  UPDATE public.riders SET current_order_id = p_order_id WHERE id = v_uid;
END;
$$;

-- 4.3 Unassign rider (assigned rider or admin, before pickup)
CREATE OR REPLACE FUNCTION public.unassign_rider(p_order_id uuid, p_reason text DEFAULT NULL)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_order public.orders%ROWTYPE;
BEGIN
  SELECT * INTO v_order FROM public.orders WHERE id = p_order_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Order not found';
  END IF;

  IF v_order.rider_id IS NULL THEN
    RETURN;
  END IF;

  IF v_order.rider_id <> v_uid AND NOT public.is_admin() THEN
    RAISE EXCEPTION 'Unauthorized';
  END IF;

  IF v_order.status NOT IN ('accepted', 'preparing', 'ready_for_pickup') THEN
    RAISE EXCEPTION 'Cannot unassign after pickup';
  END IF;

  UPDATE public.riders SET current_order_id = NULL WHERE id = v_order.rider_id;
  UPDATE public.orders SET rider_id = NULL WHERE id = p_order_id;
END;
$$;

-- 4.4 Confirm pickup (requires status = ready_for_pickup and caller = rider_id)
CREATE OR REPLACE FUNCTION public.confirm_pickup(p_order_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_order public.orders%ROWTYPE;
BEGIN
  SELECT * INTO v_order FROM public.orders WHERE id = p_order_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Order not found';
  END IF;

  IF v_order.rider_id IS DISTINCT FROM v_uid THEN
    RAISE EXCEPTION 'Only the assigned courier can confirm pickup';
  END IF;

  IF v_order.status <> 'ready_for_pickup' THEN
    RAISE EXCEPTION 'Order must be ready_for_pickup before pickup';
  END IF;

  UPDATE public.orders
  SET status = 'picked_up',
      picked_up_at = now()
  WHERE id = p_order_id;
END;
$$;

-- 4.5 Complete delivery with PIN verification & lock after 5 failed attempts
CREATE OR REPLACE FUNCTION public.complete_delivery(p_order_id uuid, p_pin text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_order public.orders%ROWTYPE;
  v_secret public.order_delivery_secrets%ROWTYPE;
  v_rider public.riders%ROWTYPE;
  v_key text;
  v_expected_pin text;
  v_new_attempts integer;
  v_new_balance integer;
BEGIN
  SELECT * INTO v_order FROM public.orders WHERE id = p_order_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Order not found';
  END IF;

  IF v_order.rider_id IS DISTINCT FROM v_uid THEN
    RAISE EXCEPTION 'Only the assigned courier can complete delivery';
  END IF;

  IF v_order.status <> 'picked_up' THEN
    RAISE EXCEPTION 'Order must be picked_up before completing delivery';
  END IF;

  SELECT * INTO v_secret FROM public.order_delivery_secrets WHERE order_id = p_order_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Delivery secret missing';
  END IF;

  IF v_secret.is_locked THEN
    RAISE EXCEPTION 'Delivery PIN is locked. Contact Admin.';
  END IF;

  SELECT decrypted_secret INTO v_key
  FROM vault.decrypted_secrets
  WHERE name = 'delivery_pin_key'
  LIMIT 1;

  v_key := COALESCE(v_key, current_setting('app.delivery_pin_key', true), 'dev_fallback_pin_key_change_in_prod');
  v_expected_pin := pgp_sym_decrypt(v_secret.encrypted_pin, v_key);

  IF v_expected_pin IS DISTINCT FROM p_pin THEN
    v_new_attempts := v_secret.failed_attempts + 1;
    IF v_new_attempts >= v_secret.max_attempts THEN
      UPDATE public.order_delivery_secrets
      SET failed_attempts = v_new_attempts, is_locked = true
      WHERE order_id = p_order_id;

      INSERT INTO public.notifications (user_id, title, body, data)
      SELECT p.id,
        'PIN Locked: ' || v_order.order_number,
        'Courier exceeded 5 failed delivery PIN attempts.',
        jsonb_build_object('order_id', v_order.id, 'alert', 'pin_locked')
      FROM public.profiles p WHERE p.role = 'admin';

      RAISE EXCEPTION 'PIN locked after 5 failed attempts. Admin notified.';
    ELSE
      UPDATE public.order_delivery_secrets
      SET failed_attempts = v_new_attempts
      WHERE order_id = p_order_id;

      RAISE EXCEPTION 'Invalid PIN. Attempts remaining: %', (v_secret.max_attempts - v_new_attempts);
    END IF;
  END IF;

  -- Mark delivered
  UPDATE public.orders
  SET status = 'delivered',
      delivered_at = now(),
      payment_status = CASE WHEN payment_method = 'cod' THEN 'paid'::public.payment_status ELSE payment_status END
  WHERE id = p_order_id;

  SELECT * INTO v_rider FROM public.riders WHERE id = v_uid FOR UPDATE;

  UPDATE public.riders
  SET current_order_id = NULL,
      cod_balance_kobo = CASE
        WHEN v_order.payment_method = 'cod' THEN cod_balance_kobo + v_order.total_kobo
        ELSE cod_balance_kobo
      END
  WHERE id = v_uid;

  -- Record rider earnings
  INSERT INTO public.rider_earnings (rider_id, order_id, delivery_fee_cut_kobo, bonus_kobo, total_earned_kobo)
  VALUES (v_uid, p_order_id, v_order.rider_earning_kobo, 0, v_order.rider_earning_kobo)
  ON CONFLICT (order_id) DO NOTHING;

  -- Record COD cash ledger entry if applicable
  IF v_order.payment_method = 'cod' THEN
    v_new_balance := v_rider.cod_balance_kobo + v_order.total_kobo;
    INSERT INTO public.rider_cash_ledger (
      rider_id, order_id, amount_collected_kobo, amount_remitted_kobo, balance_after_kobo, entry_type, notes
    ) VALUES (
      v_uid, p_order_id, v_order.total_kobo, 0, v_new_balance, 'cod_collected', 'COD collected at delivery'
    );
  END IF;

  -- Increment restaurant order_count
  UPDATE public.restaurants
  SET order_count = order_count + 1
  WHERE id = v_order.restaurant_id;
END;
$$;

-- 4.6 Restaurant Accept Order
CREATE OR REPLACE FUNCTION public.restaurant_accept_order(p_order_id uuid, p_prep_time_min integer)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_order public.orders%ROWTYPE;
BEGIN
  SELECT * INTO v_order FROM public.orders WHERE id = p_order_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Order not found'; END IF;

  IF NOT public.is_restaurant_staff(v_order.restaurant_id) AND NOT public.is_admin() THEN
    RAISE EXCEPTION 'Unauthorized';
  END IF;

  IF v_order.status <> 'placed' THEN
    RAISE EXCEPTION 'Order must be in placed status to accept';
  END IF;

  UPDATE public.orders
  SET status = 'accepted',
      accepted_at = now(),
      restaurant_prep_time_min = GREATEST(5, COALESCE(p_prep_time_min, 20))
  WHERE id = p_order_id;
END;
$$;

-- 4.7 Restaurant Mark Preparing
CREATE OR REPLACE FUNCTION public.restaurant_mark_preparing(p_order_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_order public.orders%ROWTYPE;
BEGIN
  SELECT * INTO v_order FROM public.orders WHERE id = p_order_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Order not found'; END IF;

  IF NOT public.is_restaurant_staff(v_order.restaurant_id) AND NOT public.is_admin() THEN
    RAISE EXCEPTION 'Unauthorized';
  END IF;

  IF v_order.status <> 'accepted' THEN
    RAISE EXCEPTION 'Order must be accepted before preparing';
  END IF;

  UPDATE public.orders SET status = 'preparing' WHERE id = p_order_id;
END;
$$;

-- 4.8 Restaurant Mark Ready
CREATE OR REPLACE FUNCTION public.restaurant_mark_ready(p_order_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_order public.orders%ROWTYPE;
BEGIN
  SELECT * INTO v_order FROM public.orders WHERE id = p_order_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Order not found'; END IF;

  IF NOT public.is_restaurant_staff(v_order.restaurant_id) AND NOT public.is_admin() THEN
    RAISE EXCEPTION 'Unauthorized';
  END IF;

  IF v_order.status NOT IN ('accepted', 'preparing') THEN
    RAISE EXCEPTION 'Order must be accepted or preparing';
  END IF;

  UPDATE public.orders
  SET status = 'ready_for_pickup',
      ready_at = now()
  WHERE id = p_order_id;
END;
$$;

-- 4.9 Restaurant Reject Order
CREATE OR REPLACE FUNCTION public.restaurant_reject_order(p_order_id uuid, p_reason text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_order public.orders%ROWTYPE;
BEGIN
  SELECT * INTO v_order FROM public.orders WHERE id = p_order_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Order not found'; END IF;

  IF NOT public.is_restaurant_staff(v_order.restaurant_id) AND NOT public.is_admin() THEN
    RAISE EXCEPTION 'Unauthorized';
  END IF;

  IF v_order.status <> 'placed' THEN
    RAISE EXCEPTION 'Only placed orders can be rejected';
  END IF;

  UPDATE public.orders
  SET status = 'rejected',
      cancellation_reason = COALESCE(NULLIF(trim(p_reason), ''), 'Rejected by restaurant'),
      cancelled_at = now()
  WHERE id = p_order_id;
END;
$$;

-- 4.10 Cancel Order (Customer / Staff / Admin rules)
CREATE OR REPLACE FUNCTION public.cancel_order(p_order_id uuid, p_reason text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_order public.orders%ROWTYPE;
BEGIN
  SELECT * INTO v_order FROM public.orders WHERE id = p_order_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Order not found'; END IF;

  IF public.is_admin() THEN
    IF v_order.status = 'delivered' THEN
      RAISE EXCEPTION 'Delivered orders cannot be cancelled';
    END IF;
  ELSIF v_order.customer_id = v_uid THEN
    IF v_order.status NOT IN ('pending_payment', 'placed') THEN
      RAISE EXCEPTION 'Customer can only cancel before restaurant accepts';
    END IF;
  ELSIF public.is_restaurant_staff(v_order.restaurant_id) THEN
    IF v_order.status NOT IN ('accepted', 'preparing', 'ready_for_pickup') THEN
      RAISE EXCEPTION 'Staff can only cancel accepted, preparing, or ready orders';
    END IF;
  ELSE
    RAISE EXCEPTION 'Unauthorized';
  END IF;

  IF v_order.rider_id IS NOT NULL THEN
    UPDATE public.riders SET current_order_id = NULL WHERE id = v_order.rider_id;
  END IF;

  UPDATE public.orders
  SET status = 'cancelled',
      rider_id = NULL,
      cancellation_reason = COALESCE(NULLIF(trim(p_reason), ''), 'Cancelled'),
      cancelled_at = now()
  WHERE id = p_order_id;
END;
$$;

-- 4.11 Report Delivery Failed
CREATE OR REPLACE FUNCTION public.report_delivery_failed(p_order_id uuid, p_reason text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_order public.orders%ROWTYPE;
BEGIN
  SELECT * INTO v_order FROM public.orders WHERE id = p_order_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Order not found'; END IF;

  IF v_order.rider_id IS DISTINCT FROM v_uid AND NOT public.is_admin() THEN
    RAISE EXCEPTION 'Unauthorized';
  END IF;

  IF v_order.status <> 'picked_up' THEN
    RAISE EXCEPTION 'Order must be picked_up to report delivery failed';
  END IF;

  UPDATE public.riders SET current_order_id = NULL WHERE id = v_order.rider_id;

  UPDATE public.orders
  SET status = 'delivery_failed',
      cancellation_reason = COALESCE(NULLIF(trim(p_reason), ''), 'Delivery failed'),
      cancelled_at = now()
  WHERE id = p_order_id;

  INSERT INTO public.notifications (user_id, title, body, data)
  SELECT p.id,
    'Delivery Failed: ' || v_order.order_number,
    COALESCE(p_reason, 'Courier reported delivery failure.'),
    jsonb_build_object('order_id', v_order.id, 'alert', 'delivery_failed')
  FROM public.profiles p WHERE p.role = 'admin';
END;
$$;

-- 4.12 Account Anonymization (keeps financial/order records intact)
CREATE OR REPLACE FUNCTION public.anonymize_my_account()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'Unauthenticated'; END IF;

  UPDATE public.profiles
  SET full_name = 'Deleted User',
      phone = NULL,
      avatar_url = NULL,
      is_active = false,
      updated_at = now()
  WHERE id = v_uid;

  DELETE FROM public.device_tokens WHERE user_id = v_uid;
  DELETE FROM public.addresses WHERE user_id = v_uid;
END;
$$;

-- ── 6. Service-Role Helpers for Edge Functions ──────────────────────────────
CREATE OR REPLACE FUNCTION public.calculate_distance_km(
  p_geo_a geography,
  p_geo_b geography
)
RETURNS numeric
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT ROUND((ST_Distance(p_geo_a, p_geo_b) / 1000)::numeric, 2);
$$;

CREATE OR REPLACE FUNCTION public.insert_order_delivery_secret(
  p_order_id uuid,
  p_pin text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_key text;
BEGIN
  SELECT decrypted_secret INTO v_key
  FROM vault.decrypted_secrets
  WHERE name = 'delivery_pin_key'
  LIMIT 1;

  v_key := COALESCE(v_key, current_setting('app.delivery_pin_key', true), 'dev_fallback_pin_key_change_in_prod');

  INSERT INTO public.order_delivery_secrets (order_id, encrypted_pin)
  VALUES (p_order_id, pgp_sym_encrypt(p_pin, v_key))
  ON CONFLICT (order_id) DO NOTHING;
END;
$$;

REVOKE ALL ON FUNCTION public.insert_order_delivery_secret(uuid, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.insert_order_delivery_secret(uuid, text) TO service_role;

-- ── 5. Spatial Discovery: nearby_restaurants ────────────────────────────────
CREATE OR REPLACE FUNCTION public.nearby_restaurants(
  p_lat double precision,
  p_lng double precision,
  p_limit integer DEFAULT 20,
  p_offset integer DEFAULT 0
)
RETURNS TABLE (
  id uuid,
  name text,
  slug text,
  logo_url text,
  banner_url text,
  cuisine_tags text[],
  avg_rating numeric,
  rating_count integer,
  order_count integer,
  avg_prep_time_min integer,
  price_tier text,
  is_open boolean,
  is_busy boolean,
  accepts_cod boolean,
  distance_km numeric
)
LANGUAGE sql
STABLE
SECURITY INVOKER
AS $$
  SELECT
    r.id,
    r.name,
    r.slug,
    r.logo_url,
    r.banner_url,
    r.cuisine_tags,
    r.avg_rating,
    r.rating_count,
    r.order_count,
    r.avg_prep_time_min,
    r.price_tier,
    r.is_open,
    r.is_busy,
    r.accepts_cod,
    ROUND((ST_Distance(r.location, ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography) / 1000)::numeric, 2) AS distance_km
  FROM public.restaurants r
  WHERE r.is_active = true
    AND ST_DWithin(
      r.location,
      ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography,
      r.delivery_radius_km * 1000
    )
  ORDER BY
    r.is_open DESC,
    r.is_busy ASC,
    distance_km ASC
  LIMIT p_limit
  OFFSET p_offset;
$$;

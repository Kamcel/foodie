-- ============================================================================
-- Migration 0006: Minimal Platform Admin Operations (SQL Views & RPCs)
-- All admin RPCs enforce public.is_admin() and never trust client metadata.
-- ============================================================================

-- ── 1. Approve / Reject / Suspend Staff & Rider Accounts ────────────────────
CREATE OR REPLACE FUNCTION public.admin_set_profile_approval(
  p_user_id uuid,
  p_role public.user_role,
  p_status public.approval_status
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Unauthorized: admin role required';
  END IF;

  UPDATE public.profiles
  SET role = COALESCE(p_role, role),
      approval_status = p_status,
      updated_at = now()
  WHERE id = p_user_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profile not found for user %', p_user_id;
  END IF;
END;
$$;

-- ── 2. Assign Staff Member to Restaurant ────────────────────────────────────
CREATE OR REPLACE FUNCTION public.admin_assign_restaurant_staff(
  p_restaurant_id uuid,
  p_user_id uuid,
  p_staff_role text DEFAULT 'manager'
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Unauthorized: admin role required';
  END IF;

  UPDATE public.profiles
  SET role = 'restaurant_staff',
      approval_status = 'approved',
      updated_at = now()
  WHERE id = p_user_id;

  INSERT INTO public.restaurant_staff (restaurant_id, user_id, staff_role)
  VALUES (p_restaurant_id, p_user_id, COALESCE(NULLIF(trim(p_staff_role), ''), 'manager'))
  ON CONFLICT (restaurant_id, user_id) DO UPDATE
    SET staff_role = EXCLUDED.staff_role;
END;
$$;

-- ── 3. Verify Rider Document & Optionally Approve Courier ───────────────────
CREATE OR REPLACE FUNCTION public.admin_verify_rider_document(
  p_document_id uuid,
  p_approve_rider boolean DEFAULT true
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_rider_id uuid;
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Unauthorized: admin role required';
  END IF;

  UPDATE public.rider_documents
  SET verified_by = auth.uid(),
      verified_at = now()
  WHERE id = p_document_id
  RETURNING rider_id INTO v_rider_id;

  IF v_rider_id IS NULL THEN
    RAISE EXCEPTION 'Rider document not found';
  END IF;

  IF p_approve_rider THEN
    UPDATE public.profiles
    SET role = 'rider',
        approval_status = 'approved',
        updated_at = now()
    WHERE id = v_rider_id;

    UPDATE public.riders
    SET is_active = true
    WHERE id = v_rider_id;
  END IF;
END;
$$;

-- ── 4. Manage Banners / Promotions ──────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.admin_upsert_promotion(
  p_id uuid,
  p_title text,
  p_subtitle text,
  p_image_url text,
  p_action_type text,
  p_action_value text,
  p_is_active boolean DEFAULT true,
  p_sort_order integer DEFAULT 0,
  p_expires_at timestamptz DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_id uuid;
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Unauthorized: admin role required';
  END IF;

  IF p_id IS NULL THEN
    INSERT INTO public.promotions (
      title, subtitle, image_url, action_type, action_value, is_active, sort_order, expires_at
    ) VALUES (
      p_title, p_subtitle, p_image_url, p_action_type, p_action_value, p_is_active, p_sort_order, p_expires_at
    )
    RETURNING id INTO v_id;
  ELSE
    UPDATE public.promotions
    SET title = p_title,
        subtitle = p_subtitle,
        image_url = p_image_url,
        action_type = p_action_type,
        action_value = p_action_value,
        is_active = p_is_active,
        sort_order = p_sort_order,
        expires_at = p_expires_at
    WHERE id = p_id
    RETURNING id INTO v_id;
  END IF;

  RETURN v_id;
END;
$$;

-- ── 5. Record Courier COD Cash Remittance ───────────────────────────────────
CREATE OR REPLACE FUNCTION public.admin_record_cod_remittance(
  p_rider_id uuid,
  p_amount_kobo integer,
  p_notes text DEFAULT 'Cash remitted to Foodie'
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_rider public.riders%ROWTYPE;
  v_new_balance integer;
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Unauthorized: admin role required';
  END IF;
  IF p_amount_kobo <= 0 THEN
    RAISE EXCEPTION 'Remittance amount must be positive';
  END IF;

  SELECT * INTO v_rider FROM public.riders WHERE id = p_rider_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Rider not found';
  END IF;

  v_new_balance := GREATEST(0, v_rider.cod_balance_kobo - p_amount_kobo);

  UPDATE public.riders
  SET cod_balance_kobo = v_new_balance
  WHERE id = p_rider_id;

  INSERT INTO public.rider_cash_ledger (
    rider_id, order_id, amount_collected_kobo, amount_remitted_kobo,
    balance_after_kobo, entry_type, notes
  ) VALUES (
    p_rider_id, NULL, 0, p_amount_kobo,
    v_new_balance, 'cash_remitted', COALESCE(p_notes, 'Cash remitted')
  );

  RETURN v_new_balance;
END;
$$;

-- ── 6. Admin Operational Views (security_invoker = true) ────────────────────
CREATE VIEW public.admin_pending_approvals_view
WITH (security_invoker = true) AS
SELECT
  p.id AS user_id,
  p.full_name,
  p.phone,
  p.role,
  p.approval_status,
  p.created_at,
  COUNT(rd.id) FILTER (WHERE rd.verified_at IS NULL) AS unverified_docs_count
FROM public.profiles p
LEFT JOIN public.rider_documents rd ON rd.rider_id = p.id
WHERE p.approval_status = 'pending'
GROUP BY p.id;

CREATE VIEW public.admin_orders_monitor_view
WITH (security_invoker = true) AS
SELECT
  o.id AS order_id,
  o.order_number,
  o.status,
  o.payment_method,
  o.payment_status,
  o.total_kobo,
  r.name AS restaurant_name,
  o.rider_id,
  s.is_locked AS pin_locked,
  o.placed_at,
  o.accepted_at,
  o.ready_at,
  o.picked_up_at,
  o.created_at
FROM public.orders o
JOIN public.restaurants r ON r.id = o.restaurant_id
LEFT JOIN public.order_delivery_secrets s ON s.order_id = o.id
WHERE o.status NOT IN ('delivered', 'cancelled', 'rejected')
   OR s.is_locked = true;

CREATE VIEW public.admin_refunds_queue_view
WITH (security_invoker = true) AS
SELECT
  rf.id AS refund_id,
  rf.order_id,
  o.order_number,
  rf.amount_kobo,
  rf.reason,
  rf.status,
  rf.retry_count,
  rf.gateway_refund_id,
  pay.reference AS payment_reference,
  rf.created_at,
  rf.updated_at
FROM public.refunds rf
JOIN public.orders o ON o.id = rf.order_id
LEFT JOIN public.payments pay ON pay.id = rf.payment_id;

CREATE VIEW public.admin_cod_balances_view
WITH (security_invoker = true) AS
SELECT
  rd.id AS rider_id,
  p.full_name AS rider_name,
  p.phone AS rider_phone,
  rd.vehicle_type,
  rd.vehicle_plate,
  rd.cod_balance_kobo,
  rd.is_online
FROM public.riders rd
JOIN public.profiles p ON p.id = rd.id
WHERE rd.cod_balance_kobo > 0
ORDER BY rd.cod_balance_kobo DESC;

REVOKE ALL ON public.admin_pending_approvals_view FROM anon, public;
REVOKE ALL ON public.admin_orders_monitor_view FROM anon, public;
REVOKE ALL ON public.admin_refunds_queue_view FROM anon, public;
REVOKE ALL ON public.admin_cod_balances_view FROM anon, public;

GRANT SELECT ON public.admin_pending_approvals_view TO authenticated;
GRANT SELECT ON public.admin_orders_monitor_view TO authenticated;
GRANT SELECT ON public.admin_refunds_queue_view TO authenticated;
GRANT SELECT ON public.admin_cod_balances_view TO authenticated;

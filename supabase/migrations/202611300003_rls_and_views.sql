-- ============================================================================
-- Migration 0003: Row-Level Security (RLS) Policies, Views & Realtime (v3.0)
-- ============================================================================

-- Helper: check admin role strictly from public.profiles (never JWT metadata)
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid() AND role = 'admin' AND is_active = true
  );
$$;

-- Helper: check if caller is approved staff of a restaurant
CREATE OR REPLACE FUNCTION public.is_restaurant_staff(p_restaurant_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.restaurant_staff rs
    JOIN public.profiles p ON p.id = rs.user_id
    WHERE rs.restaurant_id = p_restaurant_id
      AND rs.user_id = auth.uid()
      AND p.role = 'restaurant_staff'
      AND p.approval_status = 'approved'
      AND p.is_active = true
  );
$$;

-- Enable RLS on ALL 27 tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.addresses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.restaurants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.restaurant_staff ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.menu_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.menu_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.option_groups ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.options ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.riders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rider_documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rider_locations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rider_earnings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rider_cash_ledger ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.order_delivery_details ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.order_delivery_secrets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.order_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.order_status_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.app_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.promo_codes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.promo_redemptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.refunds ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payouts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.favorites ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.promotions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.device_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

-- ── profiles ────────────────────────────────────────────────────────────────
CREATE POLICY "profiles_select_own_or_admin"
  ON public.profiles FOR SELECT
  USING (id = auth.uid() OR public.is_admin());

CREATE POLICY "profiles_update_own_or_admin"
  ON public.profiles FOR UPDATE
  USING (id = auth.uid() OR public.is_admin())
  WITH CHECK (id = auth.uid() OR public.is_admin());

-- ── addresses ───────────────────────────────────────────────────────────────
CREATE POLICY "addresses_crud_own"
  ON public.addresses FOR ALL
  USING (user_id = auth.uid() OR public.is_admin())
  WITH CHECK (user_id = auth.uid() OR public.is_admin());

-- ── restaurants & menus ─────────────────────────────────────────────────────
CREATE POLICY "restaurants_select_active_or_staff_or_admin"
  ON public.restaurants FOR SELECT
  USING (
    is_active = true
    OR public.is_restaurant_staff(id)
    OR public.is_admin()
  );

CREATE POLICY "restaurants_update_staff_or_admin"
  ON public.restaurants FOR UPDATE
  USING (public.is_restaurant_staff(id) OR public.is_admin())
  WITH CHECK (public.is_restaurant_staff(id) OR public.is_admin());

CREATE POLICY "restaurant_staff_select_own_or_admin"
  ON public.restaurant_staff FOR SELECT
  USING (user_id = auth.uid() OR public.is_admin());

CREATE POLICY "menu_categories_select"
  ON public.menu_categories FOR SELECT
  USING (is_active = true OR public.is_restaurant_staff(restaurant_id) OR public.is_admin());

CREATE POLICY "menu_categories_manage_staff"
  ON public.menu_categories FOR ALL
  USING (public.is_restaurant_staff(restaurant_id) OR public.is_admin())
  WITH CHECK (public.is_restaurant_staff(restaurant_id) OR public.is_admin());

CREATE POLICY "menu_items_select"
  ON public.menu_items FOR SELECT
  USING (is_available = true OR public.is_restaurant_staff(restaurant_id) OR public.is_admin());

CREATE POLICY "menu_items_manage_staff"
  ON public.menu_items FOR ALL
  USING (public.is_restaurant_staff(restaurant_id) OR public.is_admin())
  WITH CHECK (public.is_restaurant_staff(restaurant_id) OR public.is_admin());

CREATE POLICY "option_groups_select"
  ON public.option_groups FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.menu_items mi
      WHERE mi.id = option_groups.menu_item_id
        AND (mi.is_available = true OR public.is_restaurant_staff(mi.restaurant_id) OR public.is_admin())
    )
  );

CREATE POLICY "option_groups_manage_staff"
  ON public.option_groups FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.menu_items mi
      WHERE mi.id = option_groups.menu_item_id
        AND (public.is_restaurant_staff(mi.restaurant_id) OR public.is_admin())
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.menu_items mi
      WHERE mi.id = option_groups.menu_item_id
        AND (public.is_restaurant_staff(mi.restaurant_id) OR public.is_admin())
    )
  );

CREATE POLICY "options_select"
  ON public.options FOR SELECT
  USING (
    is_available = true
    OR EXISTS (
      SELECT 1 FROM public.option_groups og
      JOIN public.menu_items mi ON mi.id = og.menu_item_id
      WHERE og.id = options.option_group_id
        AND (public.is_restaurant_staff(mi.restaurant_id) OR public.is_admin())
    )
  );

CREATE POLICY "options_manage_staff"
  ON public.options FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.option_groups og
      JOIN public.menu_items mi ON mi.id = og.menu_item_id
      WHERE og.id = options.option_group_id
        AND (public.is_restaurant_staff(mi.restaurant_id) OR public.is_admin())
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.option_groups og
      JOIN public.menu_items mi ON mi.id = og.menu_item_id
      WHERE og.id = options.option_group_id
        AND (public.is_restaurant_staff(mi.restaurant_id) OR public.is_admin())
    )
  );

-- ── favorites ───────────────────────────────────────────────────────────────
CREATE POLICY "favorites_crud_own"
  ON public.favorites FOR ALL
  USING (user_id = auth.uid() OR public.is_admin())
  WITH CHECK (user_id = auth.uid() OR public.is_admin());

-- ── orders (ZERO direct client UPDATE) ──────────────────────────────────────
CREATE POLICY "orders_select_by_role"
  ON public.orders FOR SELECT
  USING (
    customer_id = auth.uid()
    OR public.is_restaurant_staff(restaurant_id)
    OR rider_id = auth.uid()
    OR (
      rider_id IS NULL
      AND status IN ('accepted', 'preparing', 'ready_for_pickup')
      AND EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid() AND p.role = 'rider' AND p.approval_status = 'approved'
      )
    )
    OR public.is_admin()
  );

-- ── order_delivery_details ──────────────────────────────────────────────────
-- Customer always reads; rider ONLY after claiming; restaurant sees via view
CREATE POLICY "order_delivery_details_select"
  ON public.order_delivery_details FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.orders o
      WHERE o.id = order_delivery_details.order_id
        AND (
          o.customer_id = auth.uid()
          OR o.rider_id = auth.uid()
          OR public.is_admin()
        )
    )
  );

-- ── order_delivery_secrets (ZERO direct client SELECT) ──────────────────────
-- Only SECURITY DEFINER functions & service_role access this table.
CREATE POLICY "order_delivery_secrets_admin_only"
  ON public.order_delivery_secrets FOR SELECT
  USING (public.is_admin());

-- ── order_items ─────────────────────────────────────────────────────────────
CREATE POLICY "order_items_select"
  ON public.order_items FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.orders o
      WHERE o.id = order_items.order_id
        AND (
          o.customer_id = auth.uid()
          OR public.is_restaurant_staff(o.restaurant_id)
          OR o.rider_id = auth.uid()
          OR public.is_admin()
        )
    )
  );

-- ── order_status_events (ZERO direct client INSERT) ─────────────────────────
CREATE POLICY "order_status_events_select"
  ON public.order_status_events FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.orders o
      WHERE o.id = order_status_events.order_id
        AND (
          o.customer_id = auth.uid()
          OR public.is_restaurant_staff(o.restaurant_id)
          OR o.rider_id = auth.uid()
          OR public.is_admin()
        )
    )
  );

-- ── app_config, promo_codes, promo_redemptions ──────────────────────────────
CREATE POLICY "app_config_select_all"
  ON public.app_config FOR SELECT
  USING (true);

CREATE POLICY "promo_codes_select_active"
  ON public.promo_codes FOR SELECT
  USING (
    (is_active = true AND now() BETWEEN start_at AND expires_at)
    OR public.is_admin()
  );

CREATE POLICY "promo_redemptions_select_own"
  ON public.promo_redemptions FOR SELECT
  USING (user_id = auth.uid() OR public.is_admin());

-- ── payments, refunds, payouts ──────────────────────────────────────────────
CREATE POLICY "payments_select"
  ON public.payments FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.orders o
      WHERE o.id = payments.order_id
        AND (
          o.customer_id = auth.uid()
          OR public.is_restaurant_staff(o.restaurant_id)
          OR public.is_admin()
        )
    )
  );

CREATE POLICY "refunds_select"
  ON public.refunds FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.orders o
      WHERE o.id = refunds.order_id
        AND (
          o.customer_id = auth.uid()
          OR public.is_restaurant_staff(o.restaurant_id)
          OR public.is_admin()
        )
    )
  );

CREATE POLICY "payouts_select_own"
  ON public.payouts FOR SELECT
  USING (recipient_id = auth.uid() OR public.is_admin());

-- ── riders, documents, locations, earnings, cash ledger ─────────────────────
CREATE POLICY "riders_select"
  ON public.riders FOR SELECT
  USING (
    id = auth.uid()
    OR public.is_admin()
    OR EXISTS (
      SELECT 1 FROM public.orders o
      WHERE o.rider_id = riders.id
        AND o.status IN ('accepted', 'preparing', 'ready_for_pickup', 'picked_up')
        AND (o.customer_id = auth.uid() OR public.is_restaurant_staff(o.restaurant_id))
    )
  );

CREATE POLICY "riders_update_own"
  ON public.riders FOR UPDATE
  USING (id = auth.uid() OR public.is_admin())
  WITH CHECK (id = auth.uid() OR public.is_admin());

CREATE POLICY "rider_documents_select_insert"
  ON public.rider_documents FOR SELECT
  USING (rider_id = auth.uid() OR public.is_admin());

CREATE POLICY "rider_documents_insert_own"
  ON public.rider_documents FOR INSERT
  WITH CHECK (rider_id = auth.uid());

CREATE POLICY "rider_locations_select"
  ON public.rider_locations FOR SELECT
  USING (
    rider_id = auth.uid()
    OR public.is_admin()
    OR EXISTS (
      SELECT 1 FROM public.orders o
      WHERE o.rider_id = rider_locations.rider_id
        AND o.customer_id = auth.uid()
        AND o.status IN ('ready_for_pickup', 'picked_up')
    )
  );

CREATE POLICY "rider_locations_upsert_own"
  ON public.rider_locations FOR ALL
  USING (rider_id = auth.uid() OR public.is_admin())
  WITH CHECK (rider_id = auth.uid() OR public.is_admin());

CREATE POLICY "rider_earnings_select_own"
  ON public.rider_earnings FOR SELECT
  USING (rider_id = auth.uid() OR public.is_admin());

CREATE POLICY "rider_cash_ledger_select_own"
  ON public.rider_cash_ledger FOR SELECT
  USING (rider_id = auth.uid() OR public.is_admin());

-- ── reviews, promotions, device_tokens, notifications ───────────────────────
CREATE POLICY "reviews_select_all"
  ON public.reviews FOR SELECT
  USING (true);

CREATE POLICY "reviews_insert_own_delivered"
  ON public.reviews FOR INSERT
  WITH CHECK (
    customer_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.orders o
      WHERE o.id = reviews.order_id
        AND o.customer_id = auth.uid()
        AND o.status = 'delivered'
    )
  );

CREATE POLICY "promotions_select_active"
  ON public.promotions FOR SELECT
  USING (is_active = true OR public.is_admin());

CREATE POLICY "device_tokens_crud_own"
  ON public.device_tokens FOR ALL
  USING (user_id = auth.uid() OR public.is_admin())
  WITH CHECK (user_id = auth.uid() OR public.is_admin());

CREATE POLICY "notifications_select_update_own"
  ON public.notifications FOR SELECT
  USING (user_id = auth.uid() OR public.is_admin());

CREATE POLICY "notifications_update_own"
  ON public.notifications FOR UPDATE
  USING (user_id = auth.uid() OR public.is_admin())
  WITH CHECK (user_id = auth.uid() OR public.is_admin());

-- ── Views (Strictly security_invoker = true, authenticated only) ────────────
CREATE VIEW public.available_delivery_offers_view
WITH (security_invoker = true) AS
SELECT
  o.id AS order_id,
  o.order_number,
  o.status,
  o.ready_at,
  r.id AS restaurant_id,
  r.name AS restaurant_name,
  r.address AS restaurant_address,
  r.location AS restaurant_location,
  d.estimated_distance_km,
  d.city AS delivery_area,
  o.rider_earning_kobo
FROM public.orders o
JOIN public.restaurants r ON o.restaurant_id = r.id
JOIN public.order_delivery_details d ON o.id = d.order_id
WHERE o.status IN ('accepted', 'preparing', 'ready_for_pickup')
  AND o.rider_id IS NULL;

REVOKE ALL ON public.available_delivery_offers_view FROM anon, public;
GRANT SELECT ON public.available_delivery_offers_view TO authenticated;

-- Restaurant area/distance view (no customer phone or street)
CREATE VIEW public.restaurant_order_summary_view
WITH (security_invoker = true) AS
SELECT
  o.id AS order_id,
  o.order_number,
  o.restaurant_id,
  o.rider_id,
  o.status,
  o.subtotal_kobo,
  o.restaurant_net_kobo,
  o.payment_method,
  o.payment_status,
  o.restaurant_prep_time_min,
  o.placed_at,
  o.accepted_at,
  o.ready_at,
  d.city AS delivery_city,
  d.state AS delivery_state,
  d.estimated_distance_km
FROM public.orders o
LEFT JOIN public.order_delivery_details d ON o.id = d.order_id;

REVOKE ALL ON public.restaurant_order_summary_view FROM anon, public;
GRANT SELECT ON public.restaurant_order_summary_view TO authenticated;

-- ── Realtime Broadcast Authorization Policy for private tracking:<order_id> ─
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'realtime' AND table_name = 'messages'
  ) THEN
    EXECUTE 'ALTER TABLE realtime.messages ENABLE ROW LEVEL SECURITY;';
    EXECUTE '
      CREATE POLICY "tracking_channel_access"
      ON realtime.messages
      FOR ALL
      TO authenticated
      USING (
        topic LIKE ''tracking:%''
        AND EXISTS (
          SELECT 1 FROM public.orders o
          WHERE o.id::text = split_part(topic, '':'', 2)
            AND (
              o.customer_id = auth.uid()
              OR o.rider_id = auth.uid()
              OR public.is_admin()
            )
        )
      )
      WITH CHECK (
        topic LIKE ''tracking:%''
        AND EXISTS (
          SELECT 1 FROM public.orders o
          WHERE o.id::text = split_part(topic, '':'', 2)
            AND (
              o.customer_id = auth.uid()
              OR o.rider_id = auth.uid()
              OR public.is_admin()
            )
        )
      );
    ';
  END IF;
END $$;

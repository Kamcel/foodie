-- ============================================================================
-- Migration 0005: Default App Config & Scheduled pg_cron Sweeps (v3.0)
-- ============================================================================

-- ── 1. Platform & Pricing Configuration (all fees in integer kobo) ──────────
INSERT INTO public.app_config (key, value, description)
VALUES
  (
    'delivery_fee_formula',
    '{"base_fee_kobo": 50000, "per_km_fee_kobo": 15000, "min_fee_kobo": 50000, "max_fee_kobo": 350000}'::jsonb,
    'Distance-based delivery fee in kobo: max(min_fee, base_fee + distance_km * per_km_fee)'
  ),
  (
    'platform_service_fee_kobo',
    '{"amount_kobo": 20000}'::jsonb,
    'Flat platform service fee per order in kobo (₦200)'
  ),
  (
    'rider_formula',
    '{"base_kobo": 40000, "per_km_kobo": 12000}'::jsonb,
    'Rider earning per delivery in kobo: base_kobo + distance_km * per_km_kobo'
  ),
  (
    'cod_limits',
    '{"new_customer_max_kobo": 1000000, "rider_max_outstanding_kobo": 5000000}'::jsonb,
    'COD cap for first-time customers (₦10,000) and rider cash remittance threshold (₦50,000)'
  ),
  (
    'tax_rate_bps',
    '{"bps": 750}'::jsonb,
    'VAT rate in basis points (750 bps = 7.5%)'
  )
ON CONFLICT (key) DO NOTHING;

-- ── 2. Scheduled pg_cron Sweeps (SCHEMA.md §5.3) ────────────────────────────

-- 2.1 Auto-cancel placed orders unaccepted after 10 minutes from placed_at
SELECT cron.schedule(
  'auto_cancel_unaccepted_orders',
  '*/1 * * * *',
  $$
  UPDATE public.orders
  SET status = 'cancelled',
      cancellation_reason = 'Restaurant did not accept within 10 minutes',
      cancelled_at = now()
  WHERE status = 'placed'
    AND placed_at < now() - INTERVAL '10 minutes';
  $$
);

-- 2.2 Timeout unpaid checkout sessions after 15 minutes
SELECT cron.schedule(
  'timeout_stale_pending_payments',
  '*/2 * * * *',
  $$
  UPDATE public.orders
  SET status = 'cancelled',
      cancellation_reason = 'Payment session expired',
      cancelled_at = now()
  WHERE status = 'pending_payment'
    AND created_at < now() - INTERVAL '15 minutes';
  $$
);

-- 2.3 Timeout unassigned ready orders after 15 minutes
SELECT cron.schedule(
  'timeout_unassigned_ready_orders',
  '*/2 * * * *',
  $$
  UPDATE public.orders
  SET status = 'no_rider_found',
      cancellation_reason = 'No delivery courier available in area',
      cancelled_at = now()
  WHERE status = 'ready_for_pickup'
    AND rider_id IS NULL
    AND ready_at < now() - INTERVAL '15 minutes';
  $$
);

-- 2.4 Auto-unassign rider if claimed but not picked up 15m after ready_at
SELECT cron.schedule(
  'auto_unassign_late_rider',
  '*/2 * * * *',
  $$
  WITH late_orders AS (
    UPDATE public.orders
    SET rider_id = NULL
    WHERE status = 'ready_for_pickup'
      AND rider_id IS NOT NULL
      AND ready_at < now() - INTERVAL '15 minutes'
    RETURNING rider_id
  )
  UPDATE public.riders r
  SET current_order_id = NULL
  FROM late_orders lo
  WHERE r.id = lo.rider_id;
  $$
);

-- 2.5 Alert admin: Restaurant prep time overrun (prep time + 15m buffer)
SELECT cron.schedule(
  'alert_kitchen_prep_delay',
  '*/3 * * * *',
  $$
  INSERT INTO public.notifications (user_id, title, body, data)
  SELECT
    p.id,
    'Kitchen Delay Alert: ' || o.order_number,
    'Order has exceeded estimated prep time by >15 minutes.',
    jsonb_build_object('order_id', o.id, 'alert', 'prep_overrun')
  FROM public.orders o
  JOIN public.profiles p ON p.role = 'admin'
  WHERE o.status IN ('accepted', 'preparing')
    AND o.accepted_at + (COALESCE(o.restaurant_prep_time_min, 25) + 15) * INTERVAL '1 minute' < now()
    AND NOT EXISTS (
      SELECT 1 FROM public.notifications n
      WHERE n.data->>'order_id' = o.id::text
        AND n.data->>'alert' = 'prep_overrun'
    );
  $$
);

-- 2.6 Alert admin: Delivery transit delay (picked_up > 45 minutes)
SELECT cron.schedule(
  'alert_rider_transit_delay',
  '*/3 * * * *',
  $$
  INSERT INTO public.notifications (user_id, title, body, data)
  SELECT
    p.id,
    'Transit Delay Alert: ' || o.order_number,
    'Courier has been in transit for >45 minutes.',
    jsonb_build_object('order_id', o.id, 'alert', 'transit_overrun')
  FROM public.orders o
  JOIN public.profiles p ON p.role = 'admin'
  WHERE o.status = 'picked_up'
    AND o.picked_up_at < now() - INTERVAL '45 minutes'
    AND NOT EXISTS (
      SELECT 1 FROM public.notifications n
      WHERE n.data->>'order_id' = o.id::text
        AND n.data->>'alert' = 'transit_overrun'
    );
  $$
);

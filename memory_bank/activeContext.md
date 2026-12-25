# Active Context

## What I'm Building Right Now
Revised [SCHEMA.md](file:///c:/Users/user/Desktop/foodie/SCHEMA.md) and [PLAN.md](file:///c:/Users/user/Desktop/foodie/PLAN.md) to v3.0 per latest requirements:
1. Rider assignment decoupled from order status (`orders.rider_id` set via `claim_order`; `rider_assigned` removed from status enum; `confirm_pickup` requires `ready_for_pickup` + caller; `unassign_rider` clears `rider_id`; kitchen functions independent).
2. `order_status_events.actor_id` is nullable, with `actor_role = 'system'` for cron/webhook events.
3. Refunds rows auto-created via trigger on `rejected`/`cancelled`/`no_rider_found` if paid. Edge Function processes pending refunds idempotently. 10m auto-cancel based on `placed_at`.
4. Delivery PIN encrypted (`pgp_sym_encrypt`), customer reads via function, 5-attempt lock with admin alert.
5. `order_delivery_details` table with RLS (customer always; rider only after claiming; restaurant sees area/distance only). Realtime apps subscribe to tables directly. Views use `security_invoker = true`.
6. Realtime coordinate broadcast on private channels (`tracking:<order_id>`) with authorization policy (customer, assigned rider, admin only).
7. `orders` financial fields added: `platform_fee_kobo`, `commission_kobo`, `restaurant_net_kobo`, `rider_earning_kobo`, CHECK constraint on totals, rider formula in `app_config`, `rider_earnings` row written on delivery.
8. `pg_cron` sweeps: 10m auto-cancel on `placed_at`, 15m payment timeout, 15m unassigned ready timeout, late rider auto-unassign (15m after ready), kitchen delay alert, transit delay alert (>45m).
9. `profiles.approval_status` defaults to `pending` except for customers. Role never read from metadata. Soft account deletion / anonymization without cascade deletes.
10. `restaurants` additions: `order_count`, `avg_prep_time_min`, `price_tier`, and `nearby_restaurants(lat, lng, limit, offset)` spatial function.
11. Restored full per-table RLS matrix.

## Current Blockers
- Awaiting user approval on [SCHEMA.md](file:///c:/Users/user/Desktop/foodie/SCHEMA.md) (v3.0) before writing migrations.

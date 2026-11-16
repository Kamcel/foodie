# System Patterns — Foodie WITNESS Architecture (v3.0)

## Build Order (Strict)
UI Screens & Widgets → Freezed Models → Hive Storage → Repositories / Supabase Services → Riverpod Notifiers

## Architectural Conventions
- **WITNESS 8-Pillar clean architecture:**
  - Feature-driven folders (`data/models`, `data/services`, `data/storage`, `presentation/providers`, `presentation/screens`, `presentation/widgets`).
  - Screens = Logic Controllers (`ConsumerStatefulWidget` or `ConsumerWidget`).
  - Widgets = Pure reusable UI (`StatelessWidget` or `ConsumerWidget`). Never embed business logic or API calls in widgets.
  - Reusable app-wide widgets live in `lib/shared/` per `.clinerules`.
- **State Mutation Pattern:**
  - `Guard` -> `Cast` -> `Logic` -> `State` for union state mutations.
  - Data class states (`ProfileState`, `CartState`) use immutable `copyWith`.
  - Screen state unions (`HomeState`, `RestaurantScreenState`, `OrderState`) use Freezed union factories.
- **LSEE Data States:**
  - Every data screen must handle: `Loading` (skeleton shimmer), `Success` (populated data), `Empty` (friendly empty graphic + action), `Error` (human-readable message + retry button).
- **Monorepo Layout:**
  - `apps/customer`: Customer ordering application.
  - `apps/restaurant`: Kitchen and order management app.
  - `apps/rider`: Courier dispatch and tracking app.
  - `packages/foodie_core`: Shared design system, theme tokens, `MoneyFormatter`, core models, network client, and utilities.

## Database & State Machine Patterns
- **Database Authority:**
  - `profiles.role` and `approval_status` are non-writable by clients. Role is never read from metadata.
  - Clients get zero direct `UPDATE` on `orders` and zero `INSERT` on `order_status_events`.
  - All status transitions occur strictly through `SECURITY DEFINER` stored procedures. State events are recorded via an automatic Postgres trigger with nullable `actor_id` and `'system'` actor role support.
  - Refunds are auto-created via trigger on `rejected`/`cancelled`/`no_rider_found` if paid. An Edge Function worker processes them idempotently.
  - Delivery PIN is encrypted (`pgp_sym_encrypt`) in `order_delivery_secrets`, verified server-side in `complete_delivery(order_id, pin)`, and locked after 5 failed attempts.
- **Order States (Food Lifecycle):**
  `pending_payment` -> `placed` -> `accepted` -> `preparing` -> `ready_for_pickup` -> `picked_up` -> `delivered`
  Terminal/Exception states: `rejected`, `cancelled`, `no_rider_found`, `delivery_failed`.
- **Rider Assignment Decoupling:**
  - Couriers claim orders via `claim_order(order_id)` which sets `orders.rider_id` without changing `orders.status`.
  - `confirm_pickup` requires `status = 'ready_for_pickup'` AND `rider_id = auth.uid()`.
  - `unassign_rider` clears `orders.rider_id = NULL`.
  - Kitchen functions operate independently of `rider_id`.
- **Privacy & Subscriptions:**
  - Apps subscribe directly to tables, filtered by RLS. All views use `security_invoker = true`.
  - Customer personal address & phone are isolated in `order_delivery_details`, accessible to couriers only after claim.
  - Tracking coordinates broadcast on private channels (`tracking:<order_id>`) with explicit authorization.
- **Automated Sweeps (`pg_cron`):**
  - Auto-cancel `placed` orders unaccepted after 10m from `placed_at`.
  - 15m payment timeout; 15m unassigned ready timeout.
  - Late rider auto-unassign (>15m after ready).
  - Kitchen delay alert (prep time + 15m buffer).
  - Courier transit delay alert (>45m).
- **Financial Rigor:**
  - `orders` enforces check: `total_kobo = subtotal_kobo + delivery_fee_kobo + platform_fee_kobo + tax_kobo - discount_kobo`.
  - Includes `commission_kobo`, `restaurant_net_kobo`, and `rider_earning_kobo`.
  - `rider_earnings` row written on delivery.
  - COD limits for new customers (`<= ₦10,000`), courier cash tracking in `rider_cash_ledger`, and remittance enforcement.

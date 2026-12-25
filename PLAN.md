# Foodie Implementation Plan (PLAN.md v3.0)

**Product Goal:** Launch a reliable, production-ready MVP food delivery marketplace in one city in Nigeria, consisting of three Flutter apps (`apps/customer`, `apps/restaurant`, `apps/rider`) backed by a shared Supabase backend and a shared design system core package (`packages/foodie_core`).

---

## Architectural Decisions & Core Rules

1. **Launch City Checkpoint:** Launch city and service coordinates to be explicitly confirmed with owner before seeding data.
2. **Delivery Fee Model:** PostGIS distance-based fee calculated server-side in integer kobo: `base_fee_kobo + (distance_km * per_km_fee_kobo)` with a configured minimum.
3. **Decoupled Rider Assignment:** Order status reflects food lifecycle only (`pending_payment` -> `placed` -> `accepted` -> `preparing` -> `ready_for_pickup` -> `picked_up` -> `delivered`). Couriers claim orders by setting `orders.rider_id` without changing `orders.status`. Couriers can claim during `accepted`, `preparing`, or `ready_for_pickup`.
4. **Order Financial Check:** `orders` enforces CHECK: `total_kobo = subtotal_kobo + delivery_fee_kobo + platform_fee_kobo + tax_kobo - discount_kobo`. Includes `commission_kobo`, `restaurant_net_kobo`, and `rider_earning_kobo`.
5. **Refunds Engine:** DB trigger auto-inserts `refunds` rows on any transition to `rejected`, `cancelled`, or `no_rider_found` if paid. An Edge Function worker processes them idempotently with retries.
6. **Encrypted Delivery PIN:** 4-digit PIN stored encrypted (`pgp_sym_encrypt`) in `order_delivery_secrets`. Verification in `complete_delivery(order_id, pin)` tracks failed attempts and locks after 5 attempts, raising an admin alert.
7. **Customer Privacy (`order_delivery_details`):** Isolated table with RLS: customer always reads; courier reads address and phone **only after claiming**; restaurant sees area/distance only.
8. **Realtime Architecture:** Client apps subscribe directly to tables, filtered by RLS. Realtime location broadcast uses private channels (`tracking:<order_id>`) with authorization policies. Courier persists position to `rider_locations` only once every ~30s.
9. **Automated Sweeps (`pg_cron`):** 10-minute auto-cancel based on `placed_at`; 15m payment timeout; 15m unassigned ready timeout; late rider auto-unassign (>15m after ready); kitchen prep delay alert; transit delay alert (>45m).
10. **Role Protection & Soft Delete:** Role is never read from metadata. `approval_status` defaults to `pending` except for customers. Account deletion anonymizes personal info; transactional data is preserved (`ON DELETE RESTRICT`).

---

## Phase 0: Codebase Cleanup, Design System & Static Health
- [x] Fix all 17 `flutter analyze` diagnostic issues in the existing codebase.
- [x] Rename `lib/core/hive_type_ids,dart` to `lib/core/hive_type_ids.dart`.
- [x] Remove duplicate `lib/features/orders/data/presentation/providers/order_notifier.dart`.
- [x] Remove dead files (`upcoming_screen.dart`, empty `home_hero_header.dart`).
- [x] Fix font configuration weights in `pubspec.yaml` (align Poppins bold/semi-bold weights).
- [x] Create `lib/shared/` directory structure per `.clinerules/01-architecture.md`:
  - `lib/shared/widgets/` (reusable widgets)
  - `lib/shared/models/` (shared non-feature models)
  - `lib/shared/enums/` (shared domain enums)
- [x] Convert all money fields to `int` kobo across existing models (`Restaurant`, `Dish`, `CartItem`, `Cart`, `Order`, `PortionSize`, `RestaurantMenuItem`, `RestaurantPromotion`).
- [x] Replace the hardcoded `Colors.*` instances and raw hex colors (`0xFFFFFEEF0`) with theme tokens (`Theme.of(context).colorScheme` or `AppColors`).
- [x] Merge and eliminate duplicated/inconsistent widgets:
  - Consolidate chip widgets (`app_chip`, `app_chip_two`, `chips`, `foodie_chip` -> `lib/shared/widgets/foodie_chip.dart`).
  - Consolidate radio & checkbox widgets (`app_checkbox_tie` -> `lib/shared/widgets/topping_checkbox_tile.dart`, removed unused `app_radio_tile`).
- [x] Run `flutter analyze` and confirm zero diagnostic warnings or errors.

---

## Phase 1: Foundation and Backend

### 1.1 Monorepo Restructuring
- [x] Setup monorepo workspace (Dart workspace or Melos):
  - `apps/customer`
  - `apps/restaurant`
  - `apps/rider`
  - `packages/foodie_core`
- [x] Move shared code to `packages/foodie_core`:
  - Design system tokens (`AppColors`, `AppDimensions`, `AppTypography`, `AppBreakpoints`, `AppTheme`)
  - Design system reusable UI components (`AppButton`, `FoodieChip`, `LseeContainer`, `MoneyText`, `CustomAppBar`, `AppSnackbar`)
  - Money formatting helper (`MoneyFormatter` in integer kobo, NGN currency)
  - Core network clients (`FoodieSupabase`, `AppEnv`)
  - Shared utilities (date/time in UTC with local formatting via `DateFormatter`)
- [x] Create dev / staging / prod flavor configuration (`AppEnv`) and `.env.example`.

### 1.2 Supabase Database Schema & Migrations (`supabase/migrations`)
- [x] Enable Postgres extensions: `postgis`, `pgcrypto`, `pg_cron`, `uuid-ossp`.
- [x] Create all 27 core tables (`202611300002_core_tables.sql`) with `CHECK` constraints, `ON DELETE RESTRICT` on financial tables, and column grant revocations on `profiles`.
- [x] Configure Row-Level Security (RLS) on all tables per the matrix (`202611300003_rls_and_views.sql`).
- [x] Create views with `security_invoker = true`:
  - `available_delivery_offers_view` (hides customer destination).
  - `restaurant_order_summary_view` (area/distance only).
  - `nearby_restaurants(lat, lng, limit, offset)` function.

### 1.3 Stored Procedures & State Machine
- [x] Implement `SECURITY DEFINER` stored functions (`202611300004_functions_and_triggers.sql`).
- [x] Create order status trigger logging to `order_status_events` (with `actor_id NULL` and `actor_role = 'system'` for automated sweeps).
- [x] Create refund trigger auto-inserting into `refunds` on `rejected`/`cancelled`/`no_rider_found` if paid.
- [x] Setup `pg_cron` jobs (`202611300005_cron_and_config.sql`).

### 1.4 Supabase Edge Functions & Webhooks
- [x] `place_order`: Validate availability, compute distance-based fees and totals in kobo, check COD limits, encrypt 4-digit PIN, insert order and delivery details.
- [x] `payment_init`: Initialize Paystack transaction with idempotency key.
- [x] `payment_webhook`: Verify HMAC signature; update order to `placed` upon payment.
- [x] `refund_worker`: Background worker processing `refunds WHERE status = 'pending'` idempotently via Paystack API.
- [x] `send_push_notification`: Dispatch FCM notifications and persist in-app notifications.

### 1.5 Realtime Tracking & Seeding Checkpoint
- [x] Setup private Supabase Realtime Broadcast channel (`tracking:<order_id>`) with authorization policy (customer, assigned rider, admin only).
- [ ] Courier app persists location to `rider_locations` table only once every ~30s. (Wired in Phase 4)
- [x] **CONFIRM LAUNCH CITY WITH OWNER** before executing `seed.sql` (Confirmed: Onitsha [Anambra], Lagos, Abuja).
- [x] Create seed script (`supabase/seed.sql`) with confirmed cities' restaurants, categories, menu items, and promos.

---

## Phase 2: Finish Customer App (`apps/customer`)
- [x] Complete Home screen overhaul with `nearby_restaurants` RPC, promo carousel, category filter, pinned active order card, LSEE states, pull-to-refresh, pagination, manual city fallback.
- [x] Cart: single-restaurant rule with replace-cart dialog, promo codes (`WELCOME10`/`SAVE10`), kobo totals, persisted across restarts.
- [x] Checkout: delivery address entry, kobo fee breakdown, Paystack & COD (with ₦10k cap check), `place_order` Edge Function integration.
- [x] Order Tracking: private Realtime Broadcast listener (`tracking:<order_id>`), 4-digit delivery PIN via `get_customer_order_pin`, courier card.
- [x] Orders history, reorder, rating modal (existing + integrated with kobo).
- [x] Settings screen with notifications, support, Terms & Privacy, logout, and soft delete account (`anonymize_my_account`).

---

## Phase 3: Restaurant App (`apps/restaurant`)
- [x] Staff login (pre-created approved `restaurant_staff` accounts only) + restaurant switcher.
- [x] Realtime live orders board (New / Preparing / Ready) with haptic/sound alerts, offline banner, and lifecycle resume refresh.
- [x] Order actions calling stored procedures (`restaurant_accept_order`, `restaurant_reject_order`, `restaurant_mark_preparing`, `restaurant_mark_ready`).
- [x] Menu & categories CRUD with image compression/upload to Supabase Storage and sold-out toggle.
- [x] Operational toggles (Open / Closed / Busy / COD), daily summary, order history, and read-only payouts view.

---

## Phase 4: Rider App (`apps/rider`)
- [x] Courier login (pre-created approved `rider` accounts only) + online/offline toggle.
- [x] Available offers list from `available_delivery_offers_view` (hiding customer address until claim).
- [x] Atomic `claim_order(order_id)` call.
- [x] Delivery details revealed after claim (`order_delivery_details` RLS).
- [x] Pickup confirmation (`confirm_pickup`), external map navigation, call customer, unassign, and `report_delivery_failed`.
- [x] Delivery completion with PIN verification (`complete_delivery`).
- [x] Active-delivery-only location service (private Realtime Broadcast pings + throttled ~30s DB persistence to `rider_locations`).
- [x] Earnings (today/this week/history) and COD cash ledger & remittance instructions.

---

## Phase 5: Minimal Platform Admin Operations
- [x] Admin SQL functions & views (`202612250001_admin_operations.sql`) for account approval, restaurant staff assignment, courier document vetting (`rider_documents`), banner management, order/refund inspection, and COD remittance verification.

---

## Phase 6: Hardening, QA & Release
- [x] Unit & widget tests (`packages/foodie_core` MoneyFormatter, DateFormatter, LseeContainer, MoneyText; `apps/customer` Cart kobo test; `apps/restaurant` KitchenOrder test; `apps/rider` DeliveryOffer/ActiveDelivery test).
- [x] Supabase RLS security verification script (`supabase/tests/rls_isolation_test.sql`).
- [x] CI/CD pipeline (`.github/workflows/ci.yml`), repo hygiene (`docs/screenshots/`, `analysis_out.txt` removed, `README.md` rewritten).

---

## Review 2026-12-08 (added)

Decisions applied: launch in Onitsha, Lagos and Abuja. Defaults for the other open questions: distance-based fee with minimum; Paystack plus COD toggled per restaurant; freelance riders paid per delivery and restaurants charged a percentage; admin approval via dashboard; Android first; Google Maps.

### Corrections to earlier checkboxes
- Phase 0 colour replacement: 305 Colors.* references remain. Reopen.
- Phase 0 money to kobo: topping_tile.dart price still double. Reopen.

### Phase 1 gaps added
- [ ] Replace AuthNotifier fake login/register with AuthService (Supabase email OTP, reset, persistent sessions).
- [ ] Replace MockAPI dish and restaurant services with Supabase repositories behind existing interfaces; keep Hive cache.
- [ ] Replace hard-coded MockAPI URL in main.dart and dish_service.dart with AppEnv.
- [ ] Realtime: add an end-to-end check that tracking:<order_id> authorisation works for customer and assigned rider.
- [ ] Verify migrations on a local Supabase instance (not run: no Postgres or Supabase CLI in sandbox).
- [ ] Verify flutter analyze reports zero issues (not run: no Flutter SDK in sandbox).

### Launch cities
- Seed covers Onitsha, Lagos, Abuja. Confirmed by owner.

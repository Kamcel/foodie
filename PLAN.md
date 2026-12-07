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
- [ ] Complete Home screen overhaul with `nearby_restaurants` RPC, promo carousel, category deep links, pinned active order card, LSEE states.
- [ ] Cart: single-restaurant rule, customisation editor, promo codes, kobo totals.
- [ ] Checkout: address map pin, distance fee, payment selection (Paystack or COD with limit check), 4-digit PIN display.
- [ ] Order Tracking: private Realtime Broadcast listener, live status timeline, courier card, call button.
- [ ] Orders history, reorder, rating modal.
- [ ] Addresses CRUD, profile editing, soft delete account flow, settings.

---

## Phase 3: Restaurant App (`apps/restaurant`)
- [ ] Staff login (pre-created accounts only).
- [ ] Realtime live orders board (New / Preparing / Ready) with audio/vibration alerts.
- [ ] Order actions calling stored procedures (`accept`, `reject`, `mark_preparing`, `mark_ready`).
- [ ] Menu & categories CRUD with image compression to Supabase Storage.
- [ ] Operational toggles: Open / Closed / Busy / COD toggle.

---

## Phase 4: Rider App (`apps/rider`)
- [ ] Courier login (pre-created accounts only).
- [ ] Available offers list from `available_delivery_offers_view` (hiding customer address until claim).
- [ ] Atomic `claim_order(order_id)` call.
- [ ] Delivery details revealed after claim (`active_order_rider_view`).
- [ ] Pickup confirmation (`confirm_pickup`), external map navigation, call customer.
- [ ] Delivery completion with PIN verification (`complete_delivery`).
- [ ] Background location service (Realtime broadcast pings + periodic ~30s DB persistence).
- [ ] Cash on Delivery tracking & remittance instructions.

---

## Phase 5: Minimal Platform Admin Operations
- [ ] Admin SQL functions for account creation, courier document vetting (`rider_documents`), promo code management, refund inspection, and remittance verification.

---

## Phase 6: Hardening, QA & Release
- [ ] Comprehensive unit, repository, widget, and happy-path integration tests.
- [ ] Supabase RLS security tests (proving multi-tenant isolation, own-only read, and encrypted PIN security).
- [ ] Performance optimization, CI/CD pipeline, and Android release engineering.

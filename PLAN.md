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
- [ ] Setup monorepo workspace (Dart workspace or Melos):
  - `apps/customer`
  - `apps/restaurant`
  - `apps/rider`
  - `packages/foodie_core`
- [ ] Move shared code to `packages/foodie_core`:
  - Design system tokens (`AppColors`, `AppDimensions`, `AppTypography`, `AppBreakpoints`, `AppTheme`)
  - Design system reusable UI components (`AppButton`, `FoodieTextField`, `FoodieTag`, `LseeContainer`, `MoneyText`, etc.)
  - Money formatting helper (`MoneyFormatter` in integer kobo, NGN currency)
  - Core network clients (`SupabaseClient`, custom exceptions, interceptors)
  - Shared domain models (`User`, `Profile`, `Address`, `Restaurant`, `MenuItem`, `Order`, `OrderItem`, `RiderLocation`)
  - Shared utilities (date/time in UTC with local formatting, validators)
- [ ] Create dev / staging / prod flavor configuration and `.env.example`.

### 1.2 Supabase Database Schema & Migrations (`supabase/migrations`)
- [ ] Enable Postgres extensions: `postgis`, `pgcrypto`, `pg_cron`, `uuid-ossp`.
- [ ] Create core tables:
  - `profiles` (`id` PK, `role`, `approval_status`, `full_name`, `phone`, `avatar_url`, `is_active`) with grant revocations preventing client writes to `role` and `approval_status`.
  - `addresses` (`id`, `user_id`, `label`, `street`, `city`, `state`, `location geography(Point, 4326)`, `delivery_instructions`, `is_default`).
  - `restaurants` (`id`, `name`, `slug`, `location geography(Point, 4326)`, `delivery_radius_km`, `cuisine_tags`, `avg_rating`, `rating_count`, `order_count`, `avg_prep_time_min`, `price_tier`, `is_active`, `is_open`, `is_busy`, `accepts_cod`, `opening_hours`, `minimum_order_kobo`, `commission_rate`).
  - `restaurant_staff` (`id`, `restaurant_id`, `user_id`, `staff_role`).
  - `menu_categories` (`id`, `restaurant_id`, `name`, `sort_order`, `is_active`).
  - `menu_items` (`id`, `restaurant_id`, `category_id`, `name`, `description`, `image_url`, `base_price_kobo`, `is_available`, `sort_order`).
  - `option_groups` (`id`, `menu_item_id`, `name`, `min_selectable`, `max_selectable`, `is_required`).
  - `options` (`id`, `option_group_id`, `name`, `price_kobo`, `is_available`).
  - `riders` (`id`, `vehicle_type`, `vehicle_plate`, `is_online`, `is_active`, `current_order_id`, `rating`, `cod_balance_kobo`).
  - `rider_documents` (`id`, `rider_id`, `document_type`, `document_url`, `verified_by`, `verified_at`).
  - `rider_locations` (`rider_id` PK, `location geography(Point, 4326)`, `heading`, `updated_at`).
  - `rider_earnings` (`id`, `rider_id`, `order_id`, `delivery_fee_cut_kobo`, `bonus_kobo`, `total_earned_kobo`).
  - `rider_cash_ledger` (`id`, `rider_id`, `order_id`, `amount_collected_kobo`, `amount_remitted_kobo`, `balance_after_kobo`, `entry_type`, `notes`).
  - `orders` (`id`, `order_number`, `customer_id`, `restaurant_id`, `rider_id`, `status`, `subtotal_kobo`, `delivery_fee_kobo`, `platform_fee_kobo`, `tax_kobo`, `discount_kobo`, `total_kobo`, `commission_kobo`, `restaurant_net_kobo`, `rider_earning_kobo`, `payment_method`, `payment_status`, timestamps, CHECK constraint on totals).
  - `order_delivery_details` (`order_id` PK, `recipient_name`, `recipient_phone`, `street`, `city`, `state`, `location`, `delivery_instructions`, `estimated_distance_km`).
  - `order_delivery_secrets` (`order_id` PK, `encrypted_pin`, `failed_attempts`, `max_attempts`, `is_locked`). Zero read for couriers.
  - `order_items` (`id`, `order_id`, `menu_item_id`, `name_snapshot`, `quantity`, `unit_price_kobo`, `total_price_kobo`, `selected_options_snapshot`).
  - `order_status_events` (`id`, `order_id`, `previous_status`, `new_status`, `actor_id` nullable, `actor_role`, `notes`, `created_at`). Trigger-only insertion.
  - `app_config` (`key` PK, `value jsonb`, `description`).
  - `promo_codes` (`id`, `code`, `discount_type`, `discount_value`, `min_order_kobo`, `max_discount_kobo`, `start_at`, `expires_at`, `max_uses`, `current_uses`, `is_active`).
  - `promo_redemptions` (`id`, `promo_id`, `user_id`, `order_id`, `discount_applied_kobo`, `redeemed_at`).
  - `payments` (`id`, `order_id`, `reference`, `amount_kobo`, `currency`, `channel`, `gateway_status`, `paid_at`).
  - `refunds` (`id`, `order_id`, `payment_id`, `amount_kobo`, `reason`, `status`, `gateway_refund_id`, `retry_count`). Trigger-generated.
  - `payouts` (`id`, `recipient_id`, `recipient_role`, `amount_kobo`, `period_start`, `period_end`, `status`, `reference`).
  - `reviews` (`id`, `order_id`, `customer_id`, `restaurant_id`, `rider_id`, `restaurant_rating`, `rider_rating`, `comment`).
  - `promotions` (`id`, `title`, `subtitle`, `image_url`, `action_type`, `action_value`, `is_active`, `expires_at`).
  - `device_tokens` (`id`, `user_id`, `fcm_token`, `platform`).
  - `notifications` (`id`, `user_id`, `title`, `body`, `data`, `is_read`).
- [ ] Configure Row-Level Security (RLS) on all tables per the matrix.
- [ ] Create views with `security_invoker = true`:
  - `available_delivery_offers_view` (hides customer destination).
  - `nearby_restaurants(lat, lng, limit, offset)` function.

### 1.3 Stored Procedures & State Machine
- [ ] Implement `SECURITY DEFINER` stored functions:
  - `claim_order(order_id)` -> sets `orders.rider_id` only (status unchanged) with `SELECT FOR UPDATE NOWAIT`
  - `unassign_rider(order_id, reason)` -> clears `orders.rider_id`
  - `confirm_pickup(order_id)` -> requires `status = 'ready_for_pickup'` AND `rider_id = caller` -> sets `picked_up`
  - `complete_delivery(order_id, pin)` -> verifies decrypted PIN, tracks failed attempts, locks at 5, sets `delivered`, writes `rider_earnings` and COD ledger
  - `restaurant_accept_order(order_id, prep_time_min)`
  - `restaurant_mark_preparing(order_id)`
  - `restaurant_mark_ready(order_id)`
  - `restaurant_reject_order(order_id, reason)`
  - `cancel_order(order_id, reason)`
  - `report_delivery_failed(order_id, reason)`
- [ ] Create order status trigger logging to `order_status_events` (with `actor_id NULL` and `actor_role = 'system'` for automated sweeps).
- [ ] Create refund trigger auto-inserting into `refunds` on `rejected`/`cancelled`/`no_rider_found` if paid.
- [ ] Setup `pg_cron` jobs:
  - Auto-cancel `placed` orders unaccepted after 10m based on `placed_at`.
  - Cancel stale `pending_payment` orders after 15m.
  - Transition unassigned `ready_for_pickup` orders to `no_rider_found` after 15m.
  - Auto-unassign rider if claimed but not picked up 15m after ready.
  - Kitchen delay alert (prep time + 15m).
  - Transit delay alert (picked up > 45m).

### 1.4 Supabase Edge Functions & Webhooks
- [ ] `place_order`: Validate availability, compute distance-based fees and totals in kobo, check COD limits, encrypt 4-digit PIN, insert order and delivery details.
- [ ] `payment_init`: Initialize Paystack transaction with idempotency key.
- [ ] `payment_webhook`: Verify HMAC signature; update order to `placed` upon payment; trigger push to restaurant.
- [ ] `refund_worker`: Background cron worker processing `refunds WHERE status = 'pending'` idempotently via Paystack API with exponential backoff and alerts.
- [ ] `send_push_notification`: Dispatch FCM notifications on state transitions.

### 1.5 Realtime Tracking & Seeding Checkpoint
- [ ] Setup private Supabase Realtime Broadcast channel (`tracking:<order_id>`) with authorization policy (customer, assigned rider, admin only).
- [ ] Courier app persists location to `rider_locations` table only once every ~30s.
- [ ] **CONFIRM LAUNCH CITY WITH OWNER** before executing `seed.sql`.
- [ ] Create seed script (`supabase/seed.sql`) with confirmed city's restaurants, categories, menu items, and admin-vetted rider accounts.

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

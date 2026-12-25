# Foodie Audit (refreshed 2026-12-08)

Supersedes the 16 Nov 2026 audit. Scope: current tree after commits ceed76c, c114499, c51a90b.
Launch cities: Onitsha (Anambra), Lagos, Abuja. Defaults applied for open questions 1-6.

## 1. Summary

Backend schema, RLS, state machine, cron, and Edge Functions exist in `supabase/`. The customer client is still mostly on mock data. The restaurant and rider apps are stubs. Several Phase 0 checkboxes in PLAN.md are not true today (see section 4).

Not verified: `flutter analyze`, `flutter test`, and migrations. Flutter, Dart, Postgres and the Supabase CLI are not installed in the sandbox, so none of these were run.

## 2. Feature status

| Area | Status | Evidence |
|---|---|---|
| Auth (service) | Wired to Supabase | `auth/data/services/auth_service.dart` calls signInWithPassword, signUp, resetPasswordForEmail, verifyOTP |
| Auth (notifier) | Fake | `auth_notifier.dart` lines 37-63 use Future.delayed and User.createLocal, bypassing AuthService |
| Restaurants | Mock fallback | `restaurant_services.dart` calls /restaurants on MockAPI, falls back to mock_restaurants.dart on error |
| Home | Mock | `home_notifier.dart` filters mockRestaurants |
| Dishes | MockAPI | `dish_service.dart` hard-codes mockapi.io URL; `main.dart:18` also sets it as baseUrl |
| Cart | Client-side money | Single-restaurant test exists; totals calculated on client |
| Orders | Fake creation | `order_notifier.dart` used by cart button; OrderService hits /orders on MockAPI |
| Tracking | Realtime client wired | `tracking_screen.dart` subscribes to private channel tracking:<order_id>; OrderService path is /endpoint |
| Profile | Mock routes | `profile_service.dart` routes are commented or mock |
| Checkout | Missing | No screen |
| Settings | Missing UI | Data classes only |
| Restaurant app | Stub | apps/restaurant/lib/main.dart only |
| Rider app | Stub | apps/rider/lib/main.dart only |
| Backend schema/RLS | Present, unverified | 5 migrations, seed for 3 cities |
| Edge Functions | Present, unverified | place_order (319 lines), payment_init, payment_webhook, refund_worker, send_push_notification |

## 3. Health

- Hard-coded `Colors.` references in customer lib: 305 (PLAN.md Phase 0 says all replaced).
- Money as double: `features/dish/presentation/widgets/topping_tile.dart` `price` is double. `restaurant_enum.dart:308` feeMultiplier is double (not money, acceptable if documented).
- Tests: 2 customer tests, 1 foodie_core money formatter test. No repository, RLS, or integration tests.
- Mock data still shipped in `features/restaurant/data/mock_restaurants.dart`.

## 4. Corrections to PLAN.md checkboxes

- Phase 0 "Replace hardcoded Colors.* ... with theme tokens" is marked done but 305 references remain.
- Phase 0 "Convert all money fields to int kobo" is marked done but topping_tile price is double.
- Phase 1.1 "Create dev/staging/prod flavor configuration" is marked done; flavors not verified in this audit.
- Phase 1.5 Realtime is set up server-side and used by the tracking screen, but no end-to-end test exists.

## 5. Release blockers

- Android applicationId and namespace still `com.example.foodie` (from 16 Nov audit; re-check).
- Release signing and keystore setup not verified.
- MockAPI URL committed in source.
- `.env.example` present; confirm no real keys committed (not checked here).

## 6. Not verified in this sandbox

flutter analyze, flutter test, build_runner, migrations on a real Postgres or Supabase, Edge Function execution, RLS behaviour.

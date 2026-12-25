# Foodie — Food Delivery Marketplace Brief

## What It Is
Foodie is a three-sided food delivery marketplace launched in one city in Nigeria (Lagos), consisting of three Flutter client applications sharing a single Supabase backend and a shared design system core package (`foodie_core`):
1. **Customer App (`apps/customer`):** Browse restaurants, filter by cuisine, build cart (single-restaurant rule), pay via Paystack/COD, and track delivery live.
2. **Restaurant App (`apps/restaurant`):** Manage orders on a live board (New / Preparing / Ready), manage menu items, toggle opening status, and view daily sales.
3. **Rider App (`apps/rider`):** Courier app to accept delivery offers (atomic first-accept-wins), navigate to restaurant and customer, transmit live location during delivery via Android foreground service, and verify delivery via customer PIN.

## Platform Admin for MVP
Operated via the Supabase dashboard and custom SQL views/functions (approve restaurants & riders, manage banners, view orders & refunds).

## Key Non-Negotiables
- **One Design System:** Single package `foodie_core` used across all three apps. No hardcoded colors, sizes, or strings inside screens.
- **LSEE Pattern:** Every data screen implements Loading (skeleton), Success, Empty, Error (with retry).
- **Money Representation:** Integer in kobo (never double). One central `MoneyFormatter` helper. Currency is NGN (`₦`).
- **Timestamps:** UTC in database/storage, formatted to local time in presentation.
- **Server-Side Authority:** Totals, delivery fees, order state transitions, rider claims, and payment verifications run server-side in Supabase Postgres / Edge Functions.
- **Row-Level Security (RLS):** Enabled on every table with strict per-role policies (`customer`, `restaurant_staff`, `rider`, `admin`). Service-role key never ships in client apps.
- **Zero Secrets:** Keystores, service keys, and environment variables strictly out of git; managed via `--dart-define` and git-ignored `.env`.
- **Zero Warnings:** `flutter analyze` must report zero issues.
- **Caching & Session:** Hive CE used for offline caching and session storage; Drift avoided as there is no relational client-side requirement.

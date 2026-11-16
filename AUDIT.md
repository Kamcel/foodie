# Foodie Codebase & Architecture Audit (AUDIT.md)

**Audit Date:** November 16, 2026  
**Auditor:** Senior Flutter + Supabase Engineer  
**Target:** Foodie 3-Sided Marketplace MVP (Customer, Restaurant, Rider) — Launch City: Nigeria  
**Conventions Reference:** `.clinerules/` (WITNESS 8-Pillar Clean Architecture, LSEE States, Guard-Cast-Logic-State) & `memory_bank/`

---

## 1. Executive Summary

Foodie was started by a self-taught developer (Marcel) who laid down great visual foundations and established clean architecture guidelines (`.clinerules/01-architecture.md`). However, an exhaustive audit reveals that **the app currently runs entirely on mock data, client-side fakes, and hardcoded stubs**. No real backend exists, the Dio network layer is pointed at a throwaway MockAPI URL, auth does not hit an API or Supabase, cart and checkout instantiate fake order data in the UI layer, and order tracking renders a hardcoded static route on OpenStreetMap.

Furthermore, several critical architectural violations, 17 `flutter analyze` diagnostic issues, dead/duplicated code, 398+ hardcoded color references, monetary amounts represented as floating-point `double`s instead of kobo integers, and standard Android release blockers (`com.example.foodie`, debug signing for release) exist in the repository.

This audit details the exact reality of the codebase across every feature, layer, and configuration file.

---

## 2. Feature-by-Feature Status (Complete vs. Stubbed vs. Missing)

| Feature | UI Status | Data / Models | Storage (Hive) | API / Network | State (Riverpod) | Verdict |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Theme System** | Complete | Complete | Complete (`app_settings`) | N/A | Complete (`theme_provider.dart`), but **hardcoded to system in `main.dart`** | **90% Complete** (needs wiring in `main.dart`) |
| **Onboarding & Splash** | Complete | Complete | Complete (`onboarding_done`) | N/A | Complete (`onboarding_provider.dart`) | **Complete** |
| **Authentication** | Complete UI (Login, Register, OTP, Forgot, Reset) | Complete Freezed request/response models | Complete (`auth_box`, `user_box`) | **Bypassed**: `AuthNotifier` fakes login/register with `Future.delayed(300ms)` and `User.createLocal`. `AuthInterceptor` is commented out. | Complete UI state unions, but zero backend communication | **Stubbed Backend / Fake Auth** |
| **Profile Setup** | Complete (6-step flow, avatar picker, GPS button) | Complete Freezed models & enums | Complete (`profile_box`, `preference_storage.dart`) | `ProfileService` points to mock routes (`/user`, `/profile`, `/preferences`) | Complete `ProfileNotifier` | **80% Complete** (UI & local state complete, network stubbed) |
| **Home Screen** | Partial / Incomplete: Missing promo carousel, active order card, shimmer skeleton, deep-links, pull-to-refresh | `HomeState` exists | Complete (`favorites`, `recent_searches`) | **Zero**: Ignores Dio entirely; loads directly from `mockRestaurants` | `HomeNotifier` filters in-memory mock list | **Incomplete & Mocked** |
| **Restaurant Discovery** | Complete UI (Search, Filter modal, Cuisine chips, Cards) | Complete Freezed models | Complete (`favorites`, `recent_searches`) | `RestaurantService` calls `_dio.get('/restaurants')`, but on error silently catches and falls back to `mockRestaurants` | `RestaurantScreenNotifier` filters mock data | **Mocked Fallback** |
| **Restaurant Detail & Reviews** | Complete UI (Hero collapsing header, menu categories, reviews) | Complete models (`Restaurant`, `Review`) | None | Incomplete: `restaurant_tab_bar.dart` has `//TODO: Replace with actual dish menu when ready` | Relies on navigation extra parameters | **UI Complete, Menu Data Stubbed** |
| **Dish Customization** | Complete UI (Sizes, toppings, notes, quantity) | Complete models (`Dish`) | Complete (`dish_storage.dart`) | `DishService` hardcoded to MockAPI URL: `https://6a03b7d22afe8349b4b571b3.mockapi.io/api/v1/dishes` | `DishNotifier`, `MenuDishNotifier` | **Pointed to MockAPI** |
| **Cart** | Incomplete: No single-restaurant validation, client-side discount/tax calculation | Models use `double` for currency. Missing `restaurantId` in `Cart` | Complete (`carts`) | None | `CartNotifier` handles local additions | **Incomplete & Business Logic on Client** |
| **Checkout** | **Missing**: No checkout screen exists | Missing checkout models, payment intent models | None | None | None | **Completely Missing** |
| **Orders** | Incomplete: Active & past cards exist, but order creation is hardcoded fake in `CartScreen` button | Models use `double`. Status enum only has 3 states (`active, delivered, cancelled`) | Complete (`orders`) | `OrderService` hits `/orders` on MockAPI | Duplicated notifiers in `data/presentation` and `presentation` | **Stubbed / Fake Order Creation** |
| **Order Tracking** | Partial: Static UI with OpenStreetMap (`flutter_map`) | `Tracking` model exists | Complete (`tracking`) | `TrackingService` has `static const String _path = '/endpoint'` | `TrackingNotifier` | **Stubbed (`/endpoint`), Hardcoded Lagos Pins** |
| **Settings** | **Missing UI**: Only Freezed data classes exist | `Settings`, `NotificationSettings`, `AppPreferencesSettings` exist | None | None | None | **Missing UI, Service & Storage** |
| **User Roles & Profiles** | **Missing**: `User` model lacks `role` (`customer`, `restaurant_staff`, `rider`, `admin`) and `approvalStatus` | Has `SubScriptionType` (unrelated) | `user_box` | None | None | **Missing Platform Role Architecture** |
| **Restaurant App** | **Non-existent** | None | None | None | None | **0% (New App required)** |
| **Rider App** | **Non-existent** | None | None | None | None | **0% (New App required)** |
| **Supabase Backend** | **Non-existent**: Zero migrations, zero edge functions, zero schema | None | None | None | None | **0% (New required)** |

---

## 3. The Dio & Networking Layer Audit

### 3.1 Base URL & MockAPI.io
In `lib/main.dart` (lines 15-16):
```dart
ApiService.instance.init(
    baseUrl: 'https://6a03b7d22afe8349b4b571b3.mockapi.io/api/v1/dishes');
```
And in `lib/features/dish/data/services/dish_service.dart` (lines 8-9):
```dart
static const String _path =
    'https://6a03b7d22afe8349b4b571b3.mockapi.io/api/v1/dishes';
```
The entire networking layer is tethered to a personal MockAPI endpoint. If any other service makes a relative request (e.g., `_dio.post('/auth/login')`), it resolves to `https://6a03b7d22afe8349b4b571b3.mockapi.io/api/v1/dishes/auth/login`, which returns a 404.

### 3.2 Interceptors Status
- **`AuthInterceptor` (`lib/core/network/interceptors/auth_interceptor.dart`)**:
  - Request token injection (`Authorization: Bearer <token>`) is **completely commented out**.
  - 401 token refresh logic is **completely commented out with TODOs**.
  - All outgoing requests are unauthenticated.
- **`ErrorInterceptor` (`lib/core/network/interceptors/error_interceptor.dart`)**:
  - Functional HTTP error status code mapper, but bypasses typed Dio error payloads for custom backend errors.
- **`RetryInterceptor` & `LoggingInterceptor`**: Present and active.

### 3.3 Client-Side Fakes and Fallbacks
1. **Auth Bypass (`AuthNotifier.login` & `register`)**:
   Instead of calling `AuthApiService`, `AuthNotifier` creates a mock user locally:
   ```dart
   final user = User.createLocal(
     id: email.hashCode.toString(),
     name: email.split('@').first,
     email: email,
   );
   await _auth.saveTokens(
     accessToken: 'local_token_${email.hashCode}',
     refreshToken: 'local_refresh_${email.hashCode}',
   );
   await _user.saveUser(user);
   ```
2. **Restaurant Fallback (`RestaurantScreenNotifier.loadRestaurant`)**:
   If `_service.getAll()` fails, it catches the error and silently sets `_allRestaurant = mockRestaurants`.
3. **Cart Checkout Fake (`CartScreen`)**:
   Pressing "Checkout" does not initiate a transaction. It manufactures an `Order` object with hardcoded values (`riderName: 'Marcel(Biker)'`, `deliveryAddress: '123, HiddenVille, Nigeria'`, `estimatedDeliveryTime: '30 seconds'`) and saves it straight into `orderNotifier`.
4. **Tracking Endpoint Stub (`TrackingService`)**:
   `static const String _path = '/endpoint';` — this endpoint does not exist.

---

## 4. Code Quality, Static Analysis, Dead Code & Technical Debt

### 4.1 Flutter Analyze Diagnostic Issues (17 Issues Found)
Running `flutter analyze` produces 17 diagnostic warnings, errors, and infos:

| # | File & Line | Severity | Lint Rule | Description |
| :--- | :--- | :--- | :--- | :--- |
| 1 | `lib/core/widgets/foodie_tag.dart:79:34` | info | `deprecated_member_use` | `'withOpacity' is deprecated. Use .withValues()`. |
| 2 | `lib/features/auth/presentation/screens/sign_up_email_screen.dart:10:8` | warning | `unused_import` | Unused import: `otp_args.dart`. |
| 3 | `lib/features/cart/presentation/screens/cart_screen.dart:158:37` | warning | `unused_local_variable` | Unused variable `cartOrder`. |
| 4 | `lib/features/dish/presentation/providers/menu_dish_notifier.dart:11:17` | warning | `unused_field` | Unused field `_selcetedCategory`. |
| 5 | `lib/features/dish/presentation/widgets/dish_empty.dart:10:11` | warning | `unused_local_variable` | Unused variable `colors`. |
| 6 | `lib/features/orders/data/presentation/providers/order_notifier.dart:114:9` | info | `curly_braces_in_flow_control_structures` | Statement in `if` must be enclosed in braces. |
| 7 | `lib/features/orders/presentation/providers/order_notifier.dart:62:9` | info | `curly_braces_in_flow_control_structures` | Statement in `if` must be enclosed in braces. |
| 8 | `lib/features/orders/presentation/widgets/active_order_card.dart:96:37` | info | `deprecated_member_use` | `'withOpacity' is deprecated. Use .withValues()`. |
| 9 | `lib/features/orders/presentation/widgets/past_order_card.dart:26:67` | info | `use_full_hex_values_for_flutter_colors` | Hex color `0xFFFFFEEF0` has 9 digits instead of 8. |
| 10 | `lib/features/orders/presentation/widgets/past_order_card.dart:36:33` | info | `deprecated_member_use` | `'withOpacity' is deprecated. Use .withValues()`. |
| 11 | `lib/features/profile/presentation/screens/profile_setup_screen.dart:72:9` | info | `avoid_returning_null_for_void` | `return null;` inside void callback. |
| 12 | `lib/features/profile/presentation/widgets/steps/step3_home_address.dart:57:28` | info | `use_build_context_synchronously` | `BuildContext` used across async gap without `mounted` check. |
| 13 | `lib/features/profile/presentation/widgets/steps/step3_home_address.dart:64:26` | info | `use_build_context_synchronously` | `BuildContext` used across async gap without `mounted` check. |
| 14 | `lib/features/profile/presentation/widgets/steps/step3_home_address.dart:82:24` | info | `unnecessary_string_interpolations` | Unnecessary string interpolation `${widget.foo}`. |
| 15 | `lib/features/profile/presentation/widgets/steps/step3_home_address.dart:95:24` | info | `use_build_context_synchronously` | `BuildContext` used across async gap without `mounted` check. |
| 16 | `lib/features/restaurant/presentation/providers/restaurant_screen_notifier.dart:25:11` | warning | `unused_field` | Unused field `_selectedSortBy`. |
| 17 | `lib/features/restaurant/presentation/widgets/restaurant_review_progress.dart:13:14` | warning | `unused_element` | Unreferenced declaration `_average`. |

### 4.2 Dead Code, Typographical Errors & Structural Anomalies
- **`lib/core/hive_type_ids,dart`**: Typo in the file name itself (comma `,` instead of dot `.`).
- **`lib/features/orders/data/presentation/providers/order_notifier.dart`**: Complete accidental duplication of `lib/features/orders/presentation/providers/order_notifier.dart` inside the `data/` folder, violating the WITNESS architecture.
- **`lib/features/home/presentation/widgets/home_hero_header.dart`**: 0-byte empty file.
- **`lib/core/widgets/app_checkbox_tie.dart`**: Misspelled file name (`tie` instead of `tile`).
- **`lib/shared/`**: Defined as mandatory in `.clinerules/01-architecture.md`, but directory does not exist at all; widgets were dumped into `lib/core/widgets/`.
- **`lib/features/auth/presentation/screens/upcoming_screen.dart`**: Dead placeholder screen used as an unfinished navigation target.

### 4.3 Inventory of TODOs
- `lib/core/network/interceptors/auth_interceptor.dart:8`: `// TODO: Add token when ready`
- `lib/core/network/interceptors/auth_interceptor.dart:21`: `// TODO: call your refresh endpoint here`
- `lib/features/auth/presentation/screens/otp_verification_screen.dart:114`: `// TODO: call resend OTP API via Riverpod notifier`
- `lib/features/profile/presentation/screens/profile_setup_screen.dart:65`: `// TODO: Add return null is api is ready`
- `lib/features/profile/presentation/screens/profile_setup_screen.dart:149`: `// TODO: wire to home when page is ready`
- `lib/features/profile/presentation/widgets/steps/step3_home_address.dart:129`: `// TODO: implement GPS location`
- `lib/features/restaurant/presentation/providers/restaurant_screen_notifier.dart:228`: `// TODO: Remove mock fallback when the backend/API is ready.`
- `lib/features/restaurant/presentation/screens/restaurant_detail_screen.dart:77`: `// TODO: add real data when discard is ready`
- `lib/features/restaurant/presentation/screens/restaurant_screen.dart:70`: `// TODO: bach home`
- `lib/features/restaurant/presentation/widgets/recent_search_widget.dart:33`: `// TODO: Delete search`
- `lib/features/restaurant/presentation/widgets/restaurant_hero_header.dart:66`: `// TODO: share logic`
- `lib/features/restaurant/presentation/widgets/restaurant_tab_bar.dart:17`: `// TODO: Replace with actual dish menu when ready`

### 4.4 Hardcoded Colors, Dimensions & Strings
- **Colors**: **398 instances** of `Colors.*` (`Colors.white`, `Colors.black`, `Colors.grey`, `Colors.orange`, `Colors.red`, `Colors.transparent`) scattered directly in widgets instead of referencing `Theme.of(context).colorScheme`.
- **Custom Borders**: Auth screens (`LoginScreen`, `SignUpEmailScreen`, `ResetPasswordScreen`, `ForgotPasswordScreen`) define local helper functions `_emailBorderColor()` and `_passwordBorderColor()` returning arbitrary colors.
- **Dimensions**: **28+ raw `SizedBox(height/width: <int>)`** and **17+ raw `EdgeInsets`** bypassing `AppDimensions`.
- **Strings**: No localization or constants for UI copy. Error messages and strings are hardcoded in place.
- **Duplicated / Inconsistent Widgets**:
  - Tags/Chips: `app_chip.dart`, `app_chip_two.dart`, `chips.dart`, `foodie_chip.dart`, `foodie_tag.dart`, `restaurant_tag.dart`.
  - Radio/Checkboxes: `app_checkbox_tie.dart` vs `checkbox_tile.dart` vs `checkbox_selector.dart`; `app_radio_tile.dart` vs `radio_option.dart` vs `app_radio_group.dart`.
  - Headers & Search: `spacebar_padding.dart` vs `restaurant_search_bar.dart` vs `search_and_back.dart`.

### 4.5 Monetary Representation Violation
Across all models (`Restaurant.deliveryFee`, `Dish.price`, `CartItem.basePrice`, `Cart.deliveryFee`, `Cart.taxFee`, `Order.totalAmount`), money is defined as `double`. In UI widgets, prices are formatted ad-hoc using `toStringAsFixed(2)`, `'₦' + val`, or `'N' + val`.
This directly breaks the project non-negotiable: **Money must be an integer in kobo, never a double, with a single central formatting helper in NGN.**

---

## 5. Test Coverage Audit

- **Current Coverage:** **0.0%**.
- `test/widget_test.dart` is an empty 2-byte file.
- Zero unit tests for domain models, state machines, or repositories.
- Zero widget tests for key UI flows.
- Zero integration tests.
- Zero RLS security tests.

---

## 6. Release Blockers & Platform Configuration

### 6.1 Android
1. **Application ID:** Set to default `applicationId = "com.example.foodie"` in `android/app/build.gradle.kts`.
2. **Release Signing:** Configured to sign release builds with debug keys:
   ```kotlin
   signingConfig = signingConfigs.getByName("debug")
   ```
   No release keystore or `key.properties` configuration exists.
3. **Permissions:**
   - Main `AndroidManifest.xml` lacks explicit `android.permission.INTERNET`.
   - Lacks `android.permission.POST_NOTIFICATIONS` (Android 13+).
   - Lacks `FOREGROUND_SERVICE` and `FOREGROUND_SERVICE_LOCATION` required for couriers.
4. **Google Maps API Key:** `google_maps_flutter` is in `pubspec.yaml`, but no `<meta-data android:name="com.google.android.geo.API_KEY" .../>` exists in `AndroidManifest.xml`.

### 6.2 iOS
1. **Bundle Identifier:** Needs verification and production setup.
2. **Location Permissions:** `Info.plist` only includes `NSLocationWhenInUseUsageDescription`. Background rider tracking requires `NSLocationAlwaysAndWhenInUseUsageDescription` and UIBackgroundModes (`location`).
3. **Google Maps iOS SDK:** No API key initialization in `AppDelegate.swift`.

### 6.3 Environment & Secrets
1. `flutter_dotenv` is installed in `pubspec.yaml` but never loaded in `main.dart`.
2. No `.env` or `.env.example` file is present.
3. No flavor strategy (dev / staging / prod).

### 6.4 Hive CE vs. Drift Evaluation
The audit confirms that **Hive CE** is sufficient for session tokens, user profile cache, recent searches, cart cache, and app settings. There are no heavy relational querying requirements on the client (all joins, filters, ordering, and aggregation happen server-side in Supabase PostgREST and SQL). Introducing Drift would add unnecessary schema maintenance and build overhead. We will retain Hive CE and not add Drift.

---

## 7. Audit Conclusion & Readiness

The frontend UI designs are high quality, but the app architecture needs to be re-grounded into real engineering:
1. Extract shared design system and core infrastructure into `packages/foodie_core`.
2. Clean up dead files, fix the 17 analyzer issues, and unify duplicated widgets.
3. Replace all mock/Dio endpoints with a production Supabase backend, RLS, and Edge Functions.
4. Convert all currency fields to integer kobo.
5. Build the two missing apps (Restaurant & Rider) on the shared core.

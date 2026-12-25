import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodie_core/src/utils/app_env.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Shared Supabase initialization & client accessor for all three Foodie apps.
abstract final class FoodieSupabase {
  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  /// Initializes Supabase when `SUPABASE_URL` and `SUPABASE_ANON_KEY` are supplied
  /// via `--dart-define`. Safe no-op in offline/mock dev tests if omitted.
  static Future<void> initialize({
    String? url,
    String? anonKey,
  }) async {
    if (_initialized) return;
    final resolvedUrl = url ?? AppEnv.supabaseUrl;
    final resolvedKey = anonKey ?? AppEnv.supabaseAnonKey;

    if (resolvedUrl.isEmpty || resolvedKey.isEmpty) {
      debugPrint(
        '[FoodieSupabase] SUPABASE_URL / SUPABASE_ANON_KEY not set; '
        'skipping Supabase.initialize().',
      );
      return;
    }

    await Supabase.initialize(
      url: resolvedUrl,
      publishableKey: resolvedKey,
      debug: AppEnv.isDev && kDebugMode,
    );
    _initialized = true;
  }

  static SupabaseClient get client => Supabase.instance.client;
  static GoTrueClient get auth => client.auth;
  static String? get currentUserId => auth.currentUser?.id;
  static bool get isAuthenticated => auth.currentSession != null;
}

/// Riverpod provider exposing the shared [SupabaseClient].
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return FoodieSupabase.client;
});

/// Application environment flavor (`dev`, `staging`, `prod`).
enum AppFlavor {
  dev,
  staging,
  prod;

  static AppFlavor fromString(String value) => switch (value.toLowerCase()) {
        'prod' || 'production' => AppFlavor.prod,
        'staging' => AppFlavor.staging,
        _ => AppFlavor.dev,
      };
}

/// Environment configuration injected via `--dart-define` at build/run time.
/// Never commit real keys or service-role secrets to source control.
abstract final class AppEnv {
  static const String rawEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'dev',
  );

  static AppFlavor get flavor => AppFlavor.fromString(rawEnv);
  static bool get isProd => flavor == AppFlavor.prod;
  static bool get isDev => flavor == AppFlavor.dev;

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static const String paystackPublicKey = String.fromEnvironment(
    'PAYSTACK_PUBLIC_KEY',
    defaultValue: '',
  );

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}

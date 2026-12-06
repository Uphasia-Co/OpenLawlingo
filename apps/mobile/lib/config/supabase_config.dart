import 'package:open_lawlingo_mobile/core/app_log.dart';

/// Supabase configuration for the Lawlingo app.
///
/// Credentials are loaded from compile-time environment variables
/// using `--dart-define` flags during build:
///
/// ```bash
/// flutter run \
///   --dart-define=SUPABASE_URL=https://your-project.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=eyJhbGci...
/// ```
///
/// For CI/CD, set these as build secrets in your pipeline.
class SupabaseConfig {
  // Supabase URL — must be HTTPS in production
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'http://localhost:54321', // local dev fallback only
  );

  // Supabase anonymous public key
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '', // no default — must be provided
  );

  /// Returns true if Supabase is properly configured with a URL and Anon Key.
  static bool get isConfigured =>
      supabaseUrl.isNotEmpty &&
      supabaseUrl != 'http://localhost:54321' &&
      supabaseAnonKey.isNotEmpty;

  /// Validates that all required configuration is present.
  /// Call this at app startup before initializing Supabase.
  static void validate() {
    if (supabaseUrl.isEmpty || supabaseUrl == 'http://localhost:54321') {
      assert(() {
        // Only warn in debug mode — in release, the app will just fail gracefully
        appLog('⚠️  WARNING: Using default Supabase URL. '
            'Set SUPABASE_URL via --dart-define for production builds.');
        return true;
      }());
    }
    if (supabaseAnonKey.isEmpty) {
      assert(() {
        appLog('⚠️  WARNING: SUPABASE_ANON_KEY is empty. '
            'Set it via --dart-define for the app to function.');
        return true;
      }());
    }
  }
}

/// Build-time settings (pass with --dart-define).
class AppConfig {
  /// Where the จำมาตรา cards and statute text come from.
  static const String lawBase = String.fromEnvironment('LAW_BASE', defaultValue: 'https://law.uphasia.com');

  /// On-device model file, placed in the iOS app bundle by CI (Gemma 4 E2B,
  /// LiteRT-LM format, ~2.6 GB). If a build doesn't contain it, the app falls
  /// back to Claude, then rules.
  static const String gemmaFile = String.fromEnvironment('GEMMA_FILE', defaultValue: 'gemma-4-E2B-it.litertlm');
  static const String gemmaName = 'Gemma 4 E2B';

  /// Supabase Edge Function that calls Claude (cached, rate limited).
  static const String explainFunction = 'explain';
}

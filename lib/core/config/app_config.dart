/// Compile-time environment configuration for backend selection.
///
/// Defaults to `mock` mode so the full Phase 2 flow runs locally with zero
/// credentials. Pass `--dart-define=BACKEND=supabase`,
/// `--dart-define=SUPABASE_URL=...`, and `--dart-define=SUPABASE_ANON_KEY=...`
/// to enable live Supabase mode.
class AppConfig {
  AppConfig._();

  static const String backend = String.fromEnvironment(
    'BACKEND',
    defaultValue: 'mock',
  );

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String _anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static const String _publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: '',
  );

  static String get supabaseKey =>
      _anonKey.isNotEmpty ? _anonKey : _publishableKey;

  static bool get isLiveSupabase =>
      backend.toLowerCase() == 'supabase' &&
      supabaseUrl.isNotEmpty &&
      supabaseKey.isNotEmpty;

  static bool get isMockBackend => !isLiveSupabase;
}

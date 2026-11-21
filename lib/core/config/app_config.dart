/// Compile-time environment configuration for backend selection.
///
/// Defaults to `firebase` (live Firebase Spark Free Plan backend).
/// Pass `--dart-define=BACKEND=mock` to run completely offline/locally
/// against persistent mock Drift tables with dev OTP `'123456'`.
class AppConfig {
  AppConfig._();

  static const String backend = String.fromEnvironment(
    'BACKEND',
    defaultValue: 'firebase',
  );

  static bool get isMockBackend => backend.toLowerCase() == 'mock';

  static bool get isLiveFirebase => !isMockBackend;
}

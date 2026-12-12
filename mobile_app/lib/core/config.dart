/// Central runtime configuration for the Academic Student Companion app.
class AppConfig {
  /// Default points to Android Emulator loopback to host machine's port 3001.
  /// Override with: flutter run --dart-define=API_BASE_URL=http://127.0.0.1:3001
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3001',
  );

  /// Deterministic network timeout so slow/hung server responses recover safely.
  static const Duration requestTimeout = Duration(seconds: 5);
}

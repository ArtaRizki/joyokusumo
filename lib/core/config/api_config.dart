/// API Configuration for the Joyokusumo app.
///
/// Toggle [useApi] to switch between online (Laravel API) and
/// offline (SQLite local) modes.
class ApiConfig {
  ApiConfig._();

  /// Set to `true` to use Laravel API, `false` to use local SQLite.
  static const bool useApi = true;

  /// Base URL for the Laravel API.
  ///
  /// - Android Emulator: `http://10.0.2.2:8000/api`
  /// - iOS Simulator:    `http://localhost:8000/api`
  /// - Physical device:  `http://<YOUR_WIFI_IP>:8000/api`
  static const String baseUrl = 'http://192.168.8.85:8000/api';

  /// Connection timeout in seconds.
  static const int timeoutSeconds = 30;
}

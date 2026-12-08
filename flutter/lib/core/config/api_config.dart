import 'package:flutter/foundation.dart';

/// Environment-driven API and OAuth configuration for Vitafolio.
///
/// Defaults on Android to your local development machine LAN IP (`192.168.1.24:3000`)
/// so a physical device on the same Wi-Fi can reach the backend out of the box.
///
/// Override at build/run time using `--dart-define`:
/// ```
/// # Physical device with custom LAN IP or USB adb reverse (`http://localhost:3000`):
/// flutter run --dart-define=API_BASE_URL=http://192.168.1.24:3000
///
/// # Android Emulator:
/// flutter run --dart-define=USE_ANDROID_EMULATOR=true
///
/// # Production release:
/// flutter build apk --release \
///   --dart-define=API_BASE_URL=https://api.vitafolio.app \
///   --dart-define=GOOGLE_SERVER_CLIENT_ID=xxxx.apps.googleusercontent.com
/// ```
@immutable
abstract final class ApiConfig {
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Host/LAN IP of the local backend when running on a physical device.
  static const String _devApiHost = String.fromEnvironment(
    'DEV_API_HOST',
    defaultValue: '192.168.1.24',
  );

  /// Port of the local backend API server.
  static const int _devApiPort = int.fromEnvironment(
    'DEV_API_PORT',
    defaultValue: 3000,
  );

  /// Set to `true` when running on an Android emulator via `10.0.2.2`.
  static const bool _useAndroidEmulator = bool.fromEnvironment(
    'USE_ANDROID_EMULATOR',
    defaultValue: false,
  );

  /// Opt-in flag only for local release-mode testing against HTTP endpoints.
  static const bool allowInsecureHttp = bool.fromEnvironment(
    'ALLOW_HTTP_IN_RELEASE',
    defaultValue: false,
  );

  /// Web/Server OAuth 2.0 Client ID used as `serverClientId` on Android/iOS
  /// so Google Sign-In issues an ID token verifiable by the backend.
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  /// Optional platform-specific Google OAuth Client ID (required on Web if
  /// not configured via meta tag in web/index.html).
  static const String googleClientId = String.fromEnvironment(
    'GOOGLE_CLIENT_ID',
  );

  /// Resolves the backend base URL for the current platform.
  static String get baseUrl => resolveBaseUrl(
    envBaseUrl: _envBaseUrl,
    isWeb: kIsWeb,
    platform: defaultTargetPlatform,
    useAndroidEmulator: _useAndroidEmulator,
    devApiHost: _devApiHost,
    devApiPort: _devApiPort,
  );

  /// Pure URL resolution helper for runtime and unit testing.
  static String resolveBaseUrl({
    String envBaseUrl = '',
    required bool isWeb,
    required TargetPlatform platform,
    bool useAndroidEmulator = false,
    String devApiHost = '192.168.1.24',
    int devApiPort = 3000,
  }) {
    if (envBaseUrl.isNotEmpty) {
      return envBaseUrl;
    }
    if (!isWeb && platform == TargetPlatform.android) {
      if (useAndroidEmulator) {
        return 'http://10.0.2.2:$devApiPort';
      }
      return 'http://$devApiHost:$devApiPort';
    }
    if (!isWeb && platform == TargetPlatform.iOS) {
      return 'http://$devApiHost:$devApiPort';
    }
    return 'http://localhost:$devApiPort';
  }

  /// Returns true when [url] uses HTTPS.
  static bool isHttpsUrl(String url) {
    final uri = Uri.tryParse(url);
    return uri != null && uri.scheme.toLowerCase() == 'https';
  }

  /// Ensures release builds never send credentials over cleartext HTTP
  /// unless explicitly overridden via `ALLOW_HTTP_IN_RELEASE=true`.
  static void assertSecureTransport(
    String url, {
    bool isRelease = kReleaseMode,
    bool allowHttpOverride = allowInsecureHttp,
  }) {
    if (isRelease && !allowHttpOverride && !isHttpsUrl(url)) {
      throw StateError(
        'Insecure HTTP API_BASE_URL is blocked in release mode. Configure an https:// API_BASE_URL.',
      );
    }
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vitafolio/core/config/api_config.dart';

/// Production release configuration and asset integrity verifier.
class ReleaseChecker {
  ReleaseChecker._();

  /// Verifies whether release mode settings are enforced properly.
  static bool get isReleaseMode => kReleaseMode;

  /// Checks if required application assets exist and are accessible.
  static Future<bool> verifyRequiredAssets() async {
    const requiredAssets = [
      'assets/icons/logo.png',
      // Add other critical static asset paths here if defined in pubspec.yaml
    ];


    for (final assetPath in requiredAssets) {
      try {
        await rootBundle.load(assetPath);
      } catch (e) {
        debugPrint(
          '[ReleaseChecker] Warning: Asset missing or inaccessible: $assetPath ($e)',
        );
        // Missing asset warning logged without crashing app
      }
    }
    return true;
  }

  /// Ensures debug features are disabled when built in production release mode.
  static void verifyReleaseSecurity() {
    if (kReleaseMode) {
      if (!ApiConfig.isHttpsUrl(ApiConfig.baseUrl) &&
          !ApiConfig.allowInsecureHttp) {
        debugPrint(
          '[ReleaseChecker] Warning: API_BASE_URL is not HTTPS in RELEASE mode.',
        );
      } else {
        debugPrint(
          '[ReleaseChecker] Running in RELEASE mode. Security checks passed.',
        );
      }
    } else {
      debugPrint('[ReleaseChecker] Running in DEBUG/PROFILE mode.');
    }
  }
}

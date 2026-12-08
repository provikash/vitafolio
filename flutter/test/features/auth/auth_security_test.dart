import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vitafolio/core/config/api_config.dart';
import 'package:vitafolio/core/security/input_validator.dart';

void main() {
  group('ApiConfig baseUrl & transport security', () {
    test('resolves LAN IP for physical Android/iOS and respects overrides', () {
      expect(
        ApiConfig.resolveBaseUrl(
          isWeb: false,
          platform: TargetPlatform.android,
        ),
        'http://192.168.1.24:3000',
      );
      expect(
        ApiConfig.resolveBaseUrl(
          isWeb: false,
          platform: TargetPlatform.android,
          useAndroidEmulator: true,
        ),
        'http://10.0.2.2:3000',
      );
      expect(
        ApiConfig.resolveBaseUrl(
          envBaseUrl: 'https://api.vitafolio.app',
          isWeb: false,
          platform: TargetPlatform.android,
        ),
        'https://api.vitafolio.app',
      );
    });

    test('blocks cleartext HTTP in release mode unless explicitly overridden', () {
      expect(
        () => ApiConfig.assertSecureTransport(
          'http://api.vitafolio.app/api/v1/auth/login',
          isRelease: true,
          allowHttpOverride: false,
        ),
        throwsStateError,
      );

      expect(
        () => ApiConfig.assertSecureTransport(
          'https://api.vitafolio.app/api/v1/auth/login',
          isRelease: true,
          allowHttpOverride: false,
        ),
        returnsNormally,
      );

      expect(
        () => ApiConfig.assertSecureTransport(
          'http://10.0.2.2:3000/api/v1/auth/login',
          isRelease: false,
          allowHttpOverride: false,
        ),
        returnsNormally,
      );
    });
  });

  group('InputValidator security boundaries', () {
    test('rejects oversized email addresses (>255 chars)', () {
      final longLocal = 'a' * 250;
      expect(
        InputValidator.validateEmail('$longLocal@example.com', required: true),
        isNotNull,
      );
      expect(
        InputValidator.validateEmail('user@example.com', required: true),
        isNull,
      );
    });
  });
}

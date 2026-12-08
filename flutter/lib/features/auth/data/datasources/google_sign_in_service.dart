import 'package:google_sign_in/google_sign_in.dart';
import 'package:vitafolio/core/config/api_config.dart';
import 'package:vitafolio/features/auth/domain/entities/auth_exception.dart';

abstract interface class GoogleSignInClient {
  Future<String> signInAndGetIdToken();
  Future<void> signOut();
}

class GoogleSignInService implements GoogleSignInClient {
  GoogleSignInService({
    String? clientId,
    String? serverClientId,
  }) : _clientId = clientId ?? ApiConfig.googleClientId,
       _serverClientId = serverClientId ?? ApiConfig.googleServerClientId;

  final String _clientId;
  final String _serverClientId;
  Future<void>? _initFuture;

  Future<void> _ensureInitialized() {
    return _initFuture ??= GoogleSignIn.instance.initialize(
      clientId: _clientId.isEmpty ? null : _clientId,
      serverClientId: _serverClientId.isEmpty ? null : _serverClientId,
    );
  }

  @override
  Future<String> signInAndGetIdToken() async {
    try {
      await _ensureInitialized();

      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw const AuthException(
          code: 'GOOGLE_UNSUPPORTED_PLATFORM',
          message:
              'Google Sign-In is not supported directly on this platform yet.',
        );
      }

      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: const ['email', 'profile'],
      );

      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AuthException(
          code: 'GOOGLE_MISSING_ID_TOKEN',
          message:
              'Google did not return an ID token. Verify GOOGLE_SERVER_CLIENT_ID is configured.',
        );
      }

      return idToken;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthException(
          code: 'GOOGLE_SIGN_IN_CANCELED',
          message: 'Google sign-in was canceled.',
        );
      }
      throw AuthException(
        code: 'GOOGLE_SIGN_IN_FAILED',
        message: error.description ?? 'Google sign-in failed. Please try again.',
      );
    } on AuthException {
      rethrow;
    } catch (_) {
      throw const AuthException(
        code: 'GOOGLE_SIGN_IN_FAILED',
        message: 'Unable to complete Google sign-in right now.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _ensureInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Ignore client-side Google sign-out errors during local logout.
    }
  }
}

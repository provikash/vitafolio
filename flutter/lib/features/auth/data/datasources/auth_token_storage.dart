import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:vitafolio/features/auth/domain/entities/auth_user.dart';

abstract interface class AuthTokenStorage {
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  });

  Future<String?> getAccessToken();

  Future<String?> getRefreshToken();

  Future<void> clearTokens();

  Future<void> saveCachedUser(AuthUser user);

  Future<AuthUser?> getCachedUser();

  Future<bool> hasSkippedLogin();

  Future<void> markLoginSkipped();
}

class SecureAuthTokenStorage implements AuthTokenStorage {
  SecureAuthTokenStorage({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(
              resetOnError: true,
              storageNamespace: 'vitafolio_auth',
            ),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  static const _accessTokenKey = 'vitafolio_access_token';
  static const _refreshTokenKey = 'vitafolio_refresh_token';
  static const _cachedUserKey = 'vitafolio_cached_user';
  static const _loginSkippedKey = 'vitafolio_login_skipped';

  final FlutterSecureStorage _storage;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await Future.wait([
      _storage.write(key: _accessTokenKey, value: accessToken),
      _storage.write(key: _refreshTokenKey, value: refreshToken),
    ]);
  }

  @override
  Future<String?> getAccessToken() {
    return _storage.read(key: _accessTokenKey);
  }

  @override
  Future<String?> getRefreshToken() {
    return _storage.read(key: _refreshTokenKey);
  }

  @override
  Future<void> clearTokens() async {
    await Future.wait([
      _storage.delete(key: _accessTokenKey),
      _storage.delete(key: _refreshTokenKey),
      _storage.delete(key: _cachedUserKey),
    ]);
  }

  @override
  Future<void> saveCachedUser(AuthUser user) async {
    final json = {
      'id': user.id,
      'email': user.email,
      'fullName': user.fullName,
      'avatarUrl': user.avatarUrl,
      'emailVerified': user.emailVerified,
      'hasPassword': user.hasPassword,
      'providers': user.providers,
    };
    await _storage.write(key: _cachedUserKey, value: jsonEncode(json));
  }

  @override
  Future<AuthUser?> getCachedUser() async {
    try {
      final raw = await _storage.read(key: _cachedUserKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return AuthUser.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> hasSkippedLogin() async {
    try {
      return (await _storage.read(key: _loginSkippedKey)) == 'true';
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> markLoginSkipped() async {
    try {
      await _storage.write(key: _loginSkippedKey, value: 'true');
    } catch (_) {
      // Ignore storage errors in restricted environments
    }
  }
}

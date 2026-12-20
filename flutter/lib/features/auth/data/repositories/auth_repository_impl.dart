import 'package:flutter/foundation.dart';
import 'package:vitafolio/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:vitafolio/features/auth/data/datasources/auth_token_storage.dart';
import 'package:vitafolio/features/auth/data/datasources/google_sign_in_service.dart';
import 'package:vitafolio/features/auth/domain/entities/auth_exception.dart';
import 'package:vitafolio/features/auth/domain/entities/auth_session.dart';
import 'package:vitafolio/features/auth/domain/entities/auth_user.dart';
import 'package:vitafolio/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required AuthTokenStorage tokenStorage,
    required GoogleSignInClient googleSignInClient,
  }) : _remoteDataSource = remoteDataSource,
       _tokenStorage = tokenStorage,
       _googleSignInClient = googleSignInClient;

  final AuthRemoteDataSource _remoteDataSource;
  final AuthTokenStorage _tokenStorage;
  final GoogleSignInClient _googleSignInClient;

  String get _deviceInfo => kIsWeb ? 'web' : defaultTargetPlatform.name;

  @override
  Future<String> register({
    required String fullName,
    required String email,
    required String password,
  }) {
    return _remoteDataSource.register(
      fullName: fullName,
      email: email,
      password: password,
    );
  }

  @override
  Future<AuthSession> verifyEmail({
    required String email,
    required String otp,
  }) async {
    final session = await _remoteDataSource.verifyEmail(
      email: email,
      otp: otp,
      deviceInfo: _deviceInfo,
    );
    await _tokenStorage.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    await _tokenStorage.saveCachedUser(session.user);
    return session;
  }

  @override
  Future<String> resendVerification({required String email}) {
    return _remoteDataSource.resendVerification(email: email);
  }

  @override
  Future<AuthSession> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final session = await _remoteDataSource.loginWithEmail(
      email: email,
      password: password,
      deviceInfo: _deviceInfo,
    );
    await _tokenStorage.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    await _tokenStorage.saveCachedUser(session.user);
    return session;
  }

  @override
  Future<AuthSession> loginWithGoogle() async {
    final idToken = await _googleSignInClient.signInAndGetIdToken();
    final session = await _remoteDataSource.loginWithGoogle(
      idToken: idToken,
      deviceInfo: _deviceInfo,
    );
    await _tokenStorage.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    await _tokenStorage.saveCachedUser(session.user);
    return session;
  }

  @override
  Future<AuthUser?> restoreSession() async {
    final refreshToken = await _tokenStorage.getRefreshToken();
    final accessToken = await _tokenStorage.getAccessToken();
    if ((refreshToken == null || refreshToken.isEmpty) &&
        (accessToken == null || accessToken.isEmpty)) {
      return null;
    }

    try {
      final user = await _remoteDataSource.getMe();
      await _tokenStorage.saveCachedUser(user);
      return user;
    } on AuthException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await _tokenStorage.clearTokens();
        return null;
      }
      // Keep cached session active during temporary network/server outages
      return _tokenStorage.getCachedUser();
    } catch (_) {
      return _tokenStorage.getCachedUser();
    }
  }

  @override
  Future<void> logout() async {
    try {
      final refreshToken = await _tokenStorage.getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await _remoteDataSource.logout(refreshToken: refreshToken);
      }
    } finally {
      await Future.wait([
        _tokenStorage.clearTokens(),
        _googleSignInClient.signOut(),
      ]);
    }
  }

  @override
  Future<void> logoutAll() async {
    try {
      await _remoteDataSource.logoutAll();
    } finally {
      await Future.wait([
        _tokenStorage.clearTokens(),
        _googleSignInClient.signOut(),
      ]);
    }
  }

  @override
  Future<String> forgotPassword({required String email}) {
    return _remoteDataSource.forgotPassword(email: email);
  }

  @override
  Future<String> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) {
    return _remoteDataSource.resetPassword(
      email: email,
      otp: otp,
      newPassword: newPassword,
    );
  }

  @override
  Future<AuthUser> updateProfile({
    String? fullName,
    String? currentPassword,
    String? newPassword,
  }) async {
    final updated = await _remoteDataSource.updateProfile(
      fullName: fullName,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    await _tokenStorage.saveCachedUser(updated);
    return updated;
  }

  @override
  Future<bool> hasSkippedLogin() {
    return _tokenStorage.hasSkippedLogin();
  }

  @override
  Future<void> markLoginSkipped() {
    return _tokenStorage.markLoginSkipped();
  }
}

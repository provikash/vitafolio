import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vitafolio/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:vitafolio/features/auth/data/datasources/auth_token_storage.dart';
import 'package:vitafolio/features/auth/data/datasources/google_sign_in_service.dart';
import 'package:vitafolio/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:vitafolio/features/auth/domain/entities/auth_user.dart';

class InMemoryTokenStorage implements AuthTokenStorage {
  String? accessToken;
  String? refreshToken;
  AuthUser? cachedUser;
  bool skipped = false;

  @override
  Future<void> clearTokens() async {
    accessToken = null;
    refreshToken = null;
    cachedUser = null;
  }

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }

  @override
  Future<void> saveCachedUser(AuthUser user) async {
    cachedUser = user;
  }

  @override
  Future<AuthUser?> getCachedUser() async => cachedUser;

  @override
  Future<bool> hasSkippedLogin() async => skipped;

  @override
  Future<void> markLoginSkipped() async {
    skipped = true;
  }
}

class FakeGoogleClient implements GoogleSignInClient {
  String tokenToReturn = 'fake-google-id-token';
  bool signedOut = false;

  @override
  Future<String> signInAndGetIdToken() async => tokenToReturn;

  @override
  Future<void> signOut() async {
    signedOut = true;
  }
}

class StubHttpAdapter implements HttpClientAdapter {
  StubHttpAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }
}

ResponseBody _jsonBody(Map<String, dynamic> body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
}

void main() {
  test('AuthRemoteDataSource refreshes once for concurrent 401 responses and retries', () async {
    final storage = InMemoryTokenStorage()
      ..accessToken = 'expired-access'
      ..refreshToken = 'valid-refresh';

    var refreshCalls = 0;
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3000'));
    dio.httpClientAdapter = StubHttpAdapter((options) async {
      if (options.path == '/api/v1/auth/refresh') {
        refreshCalls++;
        return _jsonBody({
          'accessToken': 'new-access',
          'refreshToken': 'new-refresh',
          'expiresInSeconds': 900,
          'user': {
            'id': 'u1',
            'email': 'vikash@example.com',
            'fullName': 'Vikash',
            'emailVerified': true,
            'hasPassword': true,
            'providers': <String>[],
          },
        }, 200);
      }

      if (options.headers['Authorization'] == 'Bearer new-access') {
        return _jsonBody({
          'user': {
            'id': 'u1',
            'email': 'vikash@example.com',
            'fullName': 'Vikash',
            'emailVerified': true,
            'hasPassword': true,
            'providers': <String>[],
          },
        }, 200);
      }

      return _jsonBody({
        'error': {'code': 'INVALID_ACCESS_TOKEN', 'message': 'Expired'},
      }, 401);
    });

    final remote = AuthRemoteDataSource(tokenStorage: storage, dio: dio);
    final results = await Future.wait([remote.getMe(), remote.getMe()]);

    expect(refreshCalls, 1);
    expect(results.length, 2);
    expect(results[0].email, 'vikash@example.com');
    expect(await storage.getAccessToken(), 'new-access');
    expect(await storage.getRefreshToken(), 'new-refresh');
  });

  test('AuthRemoteDataSource clears tokens and emits onSessionExpired when refresh fails', () async {
    final storage = InMemoryTokenStorage()
      ..accessToken = 'expired-access'
      ..refreshToken = 'revoked-refresh';

    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3000'));
    dio.httpClientAdapter = StubHttpAdapter((options) async {
      if (options.path == '/api/v1/auth/refresh') {
        return _jsonBody({
          'error': {'code': 'REFRESH_TOKEN_REUSED', 'message': 'Revoked'},
        }, 401);
      }
      return _jsonBody({
        'error': {'code': 'INVALID_ACCESS_TOKEN', 'message': 'Expired'},
      }, 401);
    });

    final remote = AuthRemoteDataSource(tokenStorage: storage, dio: dio);
    var expiredEvents = 0;
    final sub = remote.onSessionExpired.listen((_) => expiredEvents++);

    await expectLater(remote.getMe(), throwsException);
    await Future<void>.delayed(Duration.zero);

    expect(expiredEvents, 1);
    expect(await storage.getAccessToken(), isNull);
    expect(await storage.getRefreshToken(), isNull);
    await sub.cancel();
  });

  test('AuthRepositoryImpl persists tokens on Google login and clears on logout', () async {
    final storage = InMemoryTokenStorage();
    final googleClient = FakeGoogleClient();
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3000'));
    var logoutCalled = false;

    dio.httpClientAdapter = StubHttpAdapter((options) async {
      if (options.path == '/api/v1/auth/google') {
        return _jsonBody({
          'accessToken': 'google-access',
          'refreshToken': 'google-refresh',
          'expiresInSeconds': 900,
          'user': {
            'id': 'u2',
            'email': 'g@example.com',
            'fullName': 'G User',
            'emailVerified': true,
            'hasPassword': false,
            'providers': <String>['google'],
          },
        }, 200);
      }
      if (options.path == '/api/v1/auth/logout') {
        logoutCalled = true;
        return _jsonBody({'message': 'ok'}, 200);
      }
      return _jsonBody({}, 404);
    });

    final remote = AuthRemoteDataSource(tokenStorage: storage, dio: dio);
    final repo = AuthRepositoryImpl(
      remoteDataSource: remote,
      tokenStorage: storage,
      googleSignInClient: googleClient,
    );

    final session = await repo.loginWithGoogle();
    expect(session.user.providers, ['google']);
    expect(await storage.getAccessToken(), 'google-access');

    await repo.logout();
    expect(logoutCalled, isTrue);
    expect(googleClient.signedOut, isTrue);
    expect(await storage.getAccessToken(), isNull);
    expect(await storage.getRefreshToken(), isNull);
  });
}

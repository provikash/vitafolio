import 'dart:async';
import 'package:dio/dio.dart';
import 'package:vitafolio/core/config/api_config.dart';
import 'package:vitafolio/features/auth/data/datasources/auth_token_storage.dart';
import 'package:vitafolio/features/auth/domain/entities/auth_exception.dart';
import 'package:vitafolio/features/auth/domain/entities/auth_session.dart';
import 'package:vitafolio/features/auth/domain/entities/auth_user.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource({
    required AuthTokenStorage tokenStorage,
    Dio? dio,
    String? baseUrl,
  }) : _tokenStorage = tokenStorage,
       _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: baseUrl ?? ApiConfig.baseUrl,
               connectTimeout: const Duration(seconds: 10),
               receiveTimeout: const Duration(seconds: 15),
               headers: const {
                 'Content-Type': 'application/json',
                 'Accept': 'application/json',
               },
             ),
           ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: _onRequest,
        onError: _onError,
      ),
    );
  }

  final AuthTokenStorage _tokenStorage;
  final Dio _dio;
  final StreamController<void> _sessionExpiredController =
      StreamController<void>.broadcast();

  Completer<String?>? _refreshCompleter;

  Dio get client => _dio;

  Stream<void> get onSessionExpired => _sessionExpiredController.stream;

  Future<void> _onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      ApiConfig.assertSecureTransport(options.uri.toString());
    } on StateError catch (error) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          type: DioExceptionType.unknown,
          message: error.message,
        ),
      );
      return;
    }

    if (options.extra['skipAuth'] != true) {
      final token = await _tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  Future<void> _onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final request = err.requestOptions;
    final statusCode = err.response?.statusCode;
    final isRetry = request.extra['isAuthRetry'] == true;
    final skipAuth = request.extra['skipAuth'] == true;

    if (statusCode != 401 || isRetry || skipAuth) {
      handler.next(err);
      return;
    }

    final newAccessToken = await _refreshAccessToken();
    if (newAccessToken == null) {
      handler.next(err);
      return;
    }

    try {
      final retryOptions = request.copyWith(
        headers: {
          ...request.headers,
          'Authorization': 'Bearer $newAccessToken',
        },
        extra: {
          ...request.extra,
          'isAuthRetry': true,
        },
      );
      final response = await _dio.fetch<dynamic>(retryOptions);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      handler.next(retryErr);
    }
  }

  Future<String?> _refreshAccessToken() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;

    try {
      final refreshToken = await _tokenStorage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        await _tokenStorage.clearTokens();
        _sessionExpiredController.add(null);
        completer.complete(null);
        return null;
      }

      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/refresh',
        data: {'refreshToken': refreshToken},
        options: Options(extra: const {'skipAuth': true}),
      );

      final session = AuthSession.fromJson(response.data!);
      await _tokenStorage.saveTokens(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );
      completer.complete(session.accessToken);
      return session.accessToken;
    } catch (_) {
      await _tokenStorage.clearTokens();
      _sessionExpiredController.add(null);
      completer.complete(null);
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<String> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    return _guard(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/register',
        data: {
          'fullName': fullName,
          'email': email,
          'password': password,
        },
        options: Options(extra: const {'skipAuth': true}),
      );
      return response.data?['message'] as String? ??
          'Verification code sent to your email.';
    });
  }

  Future<AuthSession> verifyEmail({
    required String email,
    required String otp,
    String? deviceInfo,
  }) async {
    return _guard(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/verify-email',
        data: {
          'email': email,
          'otp': otp,
          'deviceInfo': ?deviceInfo,
        },
        options: Options(extra: const {'skipAuth': true}),
      );
      return AuthSession.fromJson(response.data!);
    });
  }

  Future<String> resendVerification({required String email}) async {
    return _guard(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/resend-verification',
        data: {'email': email},
        options: Options(extra: const {'skipAuth': true}),
      );
      return response.data?['message'] as String? ??
          'Verification code sent.';
    });
  }

  Future<AuthSession> loginWithEmail({
    required String email,
    required String password,
    String? deviceInfo,
  }) async {
    return _guard(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/login',
        data: {
          'email': email,
          'password': password,
          'deviceInfo': ?deviceInfo,
        },
        options: Options(extra: const {'skipAuth': true}),
      );
      return AuthSession.fromJson(response.data!);
    });
  }

  Future<AuthSession> loginWithGoogle({
    required String idToken,
    String? deviceInfo,
  }) async {
    return _guard(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/google',
        data: {
          'idToken': idToken,
          'deviceInfo': ?deviceInfo,
        },
        options: Options(extra: const {'skipAuth': true}),
      );
      return AuthSession.fromJson(response.data!);
    });
  }

  Future<AuthUser> getMe() async {
    return _guard(() async {
      final response = await _dio.get<Map<String, dynamic>>('/api/v1/auth/me');
      return AuthUser.fromJson(response.data!['user'] as Map<String, dynamic>);
    });
  }

  Future<void> logout({required String refreshToken}) async {
    return _guard(() async {
      await _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/logout',
        data: {'refreshToken': refreshToken},
        options: Options(extra: const {'skipAuth': true}),
      );
    });
  }

  Future<void> logoutAll() async {
    return _guard(() async {
      await _dio.post<Map<String, dynamic>>('/api/v1/auth/logout-all');
    });
  }

  Future<String> forgotPassword({required String email}) async {
    return _guard(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/forgot-password',
        data: {'email': email},
        options: Options(extra: const {'skipAuth': true}),
      );
      return response.data?['message'] as String? ??
          'Password reset code sent if the email exists.';
    });
  }

  Future<String> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    return _guard(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/reset-password',
        data: {
          'email': email,
          'otp': otp,
          'newPassword': newPassword,
        },
        options: Options(extra: const {'skipAuth': true}),
      );
      return response.data?['message'] as String? ??
          'Password updated successfully.';
    });
  }

  Future<AuthUser> updateProfile({
    String? fullName,
    String? currentPassword,
    String? newPassword,
  }) async {
    return _guard(() async {
      final payload = <String, dynamic>{};
      if (fullName != null) payload['fullName'] = fullName;
      if (currentPassword != null) payload['currentPassword'] = currentPassword;
      if (newPassword != null) payload['newPassword'] = newPassword;

      final response = await _dio.patch<Map<String, dynamic>>(
        '/api/v1/auth/me',
        data: payload,
      );
      return AuthUser.fromJson(
        response.data?['user'] as Map<String, dynamic>? ?? const {},
      );
    });
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (error) {
      throw _mapDioException(error);
    }
  }

  AuthException _mapDioException(DioException error) {
    final responseData = error.response?.data;
    if (responseData is Map<String, dynamic>) {
      final errObj = responseData['error'];
      if (errObj is Map<String, dynamic>) {
        return AuthException(
          code: errObj['code'] as String? ?? 'API_ERROR',
          message:
              errObj['message'] as String? ?? 'Request failed. Please try again.',
          statusCode: error.response?.statusCode,
        );
      }
    }

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return const AuthException(
        code: 'NETWORK_ERROR',
        message: 'Unable to reach Vitafolio server. Check your connection.',
      );
    }

    return AuthException(
      code: 'API_ERROR',
      message: error.message ?? 'An unexpected network error occurred.',
      statusCode: error.response?.statusCode,
    );
  }
}

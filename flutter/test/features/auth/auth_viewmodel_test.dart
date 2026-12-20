import 'package:flutter_test/flutter_test.dart';
import 'package:vitafolio/core/security/input_validator.dart';
import 'package:vitafolio/features/auth/domain/entities/auth_exception.dart';
import 'package:vitafolio/features/auth/domain/entities/auth_session.dart';
import 'package:vitafolio/features/auth/domain/entities/auth_user.dart';
import 'package:vitafolio/features/auth/domain/repositories/auth_repository.dart';
import 'package:vitafolio/features/auth/presentation/viewmodels/auth_viewmodel.dart';

class FakeAuthRepository implements AuthRepository {
  AuthUser? restoredUser;
  AuthException? nextError;
  bool googleShouldCancel = false;
  bool skippedLogin = false;

  static const sampleUser = AuthUser(
    id: 'user-1',
    email: 'vikash@example.com',
    fullName: 'Vikash',
    emailVerified: true,
    hasPassword: true,
    providers: ['google'],
  );

  static const sampleSession = AuthSession(
    accessToken: 'access-123',
    refreshToken: 'refresh-123',
    expiresInSeconds: 900,
    user: sampleUser,
  );

  @override
  Future<String> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    if (nextError != null) throw nextError!;
    return 'Verification code sent to your email.';
  }

  @override
  Future<AuthSession> verifyEmail({
    required String email,
    required String otp,
  }) async {
    if (nextError != null) throw nextError!;
    return sampleSession;
  }

  @override
  Future<String> resendVerification({required String email}) async {
    if (nextError != null) throw nextError!;
    return 'Code resent.';
  }

  @override
  Future<AuthSession> loginWithEmail({
    required String email,
    required String password,
  }) async {
    if (nextError != null) throw nextError!;
    return sampleSession;
  }

  @override
  Future<AuthSession> loginWithGoogle() async {
    if (googleShouldCancel) {
      throw const AuthException(
        code: 'GOOGLE_SIGN_IN_CANCELED',
        message: 'Google sign-in was canceled.',
      );
    }
    if (nextError != null) throw nextError!;
    return sampleSession;
  }

  @override
  Future<AuthUser?> restoreSession() async => restoredUser;

  @override
  Future<void> logout() async {}

  @override
  Future<void> logoutAll() async {}

  @override
  Future<String> forgotPassword({required String email}) async {
    if (nextError != null) throw nextError!;
    return 'Reset code sent.';
  }

  @override
  Future<String> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    if (nextError != null) throw nextError!;
    return 'Password updated.';
  }

  @override
  Future<AuthUser> updateProfile({
    String? fullName,
    String? currentPassword,
    String? newPassword,
  }) async {
    if (nextError != null) throw nextError!;
    final base = restoredUser ?? sampleUser;
    final updated = AuthUser(
      id: base.id,
      email: base.email,
      fullName: fullName ?? base.fullName,
      avatarUrl: base.avatarUrl,
      emailVerified: base.emailVerified,
      hasPassword: newPassword != null ? true : base.hasPassword,
      providers: base.providers,
    );
    restoredUser = updated;
    return updated;
  }

  @override
  Future<bool> hasSkippedLogin() async => skippedLogin;

  @override
  Future<void> markLoginSkipped() async {
    skippedLogin = true;
  }
}

void main() {
  group('InputValidator auth checks', () {
    test('validates password strength and 6-digit OTP', () {
      expect(InputValidator.validatePassword('short1'), isNotNull);
      expect(InputValidator.validatePassword('onlyletters'), isNotNull);
      expect(InputValidator.validatePassword('12345678'), isNotNull);
      expect(InputValidator.validatePassword('Password123'), isNull);

      expect(InputValidator.validateOtp('12345'), isNotNull);
      expect(InputValidator.validateOtp('12345a'), isNotNull);
      expect(InputValidator.validateOtp('123456'), isNull);
    });
  });

  group('AuthViewModel', () {
    test('registers, verifies email, and authenticates user', () async {
      final repo = FakeAuthRepository();
      final vm = AuthViewModel(repo);

      final registered = await vm.register(
        fullName: 'Vikash',
        email: 'Vikash@Example.com',
        password: 'Password123',
      );
      expect(registered, isTrue);
      expect(vm.state.pendingVerificationEmail, 'vikash@example.com');

      final verified = await vm.verifyEmail(
        email: 'vikash@example.com',
        otp: '123456',
      );
      expect(verified, isTrue);
      expect(vm.state.isAuthenticated, isTrue);
      expect(vm.state.user?.email, 'vikash@example.com');
    });

    test('sets pendingVerificationEmail when login reports EMAIL_NOT_VERIFIED', () async {
      final repo = FakeAuthRepository()
        ..nextError = const AuthException(
          code: 'EMAIL_NOT_VERIFIED',
          message: 'Please verify your email address before signing in.',
          statusCode: 403,
        );
      final vm = AuthViewModel(repo);

      final ok = await vm.loginWithEmail(
        email: 'unverified@example.com',
        password: 'Password123',
      );
      expect(ok, isFalse);
      expect(vm.state.pendingVerificationEmail, 'unverified@example.com');
      expect(vm.state.errorMessage, contains('verify'));
    });

    test('suppresses error banner when Google sign-in is canceled', () async {
      final repo = FakeAuthRepository()..googleShouldCancel = true;
      final vm = AuthViewModel(repo);

      final ok = await vm.loginWithGoogle();
      expect(ok, isFalse);
      expect(vm.state.errorMessage, isNull);
    });

    test('logs out and clears authenticated state', () async {
      final repo = FakeAuthRepository()
        ..restoredUser = FakeAuthRepository.sampleUser;
      final vm = AuthViewModel(repo);

      await vm.restoreSession();
      expect(vm.state.isAuthenticated, isTrue);

      await vm.logout();
      expect(vm.state.isAuthenticated, isFalse);
      expect(vm.state.status, AuthStatus.unauthenticated);
    });
  });
}

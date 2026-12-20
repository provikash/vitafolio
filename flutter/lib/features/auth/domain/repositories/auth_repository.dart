import 'package:vitafolio/features/auth/domain/entities/auth_session.dart';
import 'package:vitafolio/features/auth/domain/entities/auth_user.dart';

abstract interface class AuthRepository {
  Future<String> register({
    required String fullName,
    required String email,
    required String password,
  });

  Future<AuthSession> verifyEmail({
    required String email,
    required String otp,
  });

  Future<String> resendVerification({required String email});

  Future<AuthSession> loginWithEmail({
    required String email,
    required String password,
  });

  Future<AuthSession> loginWithGoogle();

  Future<AuthUser?> restoreSession();

  Future<void> logout();

  Future<void> logoutAll();

  Future<String> forgotPassword({required String email});

  Future<String> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  });

  Future<AuthUser> updateProfile({
    String? fullName,
    String? currentPassword,
    String? newPassword,
  });

  Future<bool> hasSkippedLogin();

  Future<void> markLoginSkipped();
}

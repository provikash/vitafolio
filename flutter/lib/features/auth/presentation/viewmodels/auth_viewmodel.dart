import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vitafolio/core/security/exception_handler.dart';
import 'package:vitafolio/features/auth/domain/entities/auth_exception.dart';
import 'package:vitafolio/features/auth/domain/entities/auth_user.dart';
import 'package:vitafolio/features/auth/domain/repositories/auth_repository.dart';
import 'package:vitafolio/features/auth/presentation/providers/auth_providers.dart';

enum AuthStatus { initial, authenticated, unauthenticated }

@immutable
class AuthState {
  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.isLoading = false,
    this.errorMessage,
    this.infoMessage,
    this.pendingVerificationEmail,
  });

  final AuthStatus status;
  final AuthUser? user;
  final bool isLoading;
  final String? errorMessage;
  final String? infoMessage;
  final String? pendingVerificationEmail;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null;

  AuthState copyWith({
    AuthStatus? status,
    AuthUser? user,
    bool clearUser = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    String? infoMessage,
    bool clearInfo = false,
    String? pendingVerificationEmail,
    bool clearPendingEmail = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
      pendingVerificationEmail: clearPendingEmail
          ? null
          : (pendingVerificationEmail ?? this.pendingVerificationEmail),
    );
  }
}

class AuthViewModel extends StateNotifier<AuthState> {
  AuthViewModel(this._repository) : super(const AuthState());

  final AuthRepository _repository;
  Future<void>? _restoreFuture;

  Future<void> restoreSession() {
    if (state.status != AuthStatus.initial && state.isAuthenticated) {
      return Future.value();
    }
    return _restoreFuture ??= _performRestoreSession();
  }

  Future<void> _performRestoreSession() async {
    try {
      final user = await _repository.restoreSession();
      if (user != null) {
        state = state.copyWith(
          status: AuthStatus.authenticated,
          user: user,
          clearError: true,
        );
      } else {
        state = state.copyWith(
          status: AuthStatus.unauthenticated,
          clearUser: true,
        );
      }
    } catch (_) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        clearUser: true,
      );
    } finally {
      _restoreFuture = null;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      final message = await _repository.register(
        fullName: fullName,
        email: email,
        password: password,
      );
      state = state.copyWith(
        isLoading: false,
        pendingVerificationEmail: email.trim().toLowerCase(),
        infoMessage: message,
      );
      return true;
    } catch (error, stackTrace) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _formatError(error, stackTrace, 'register'),
      );
      return false;
    }
  }

  Future<bool> verifyEmail({
    required String email,
    required String otp,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      final session = await _repository.verifyEmail(email: email, otp: otp);
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: session.user,
        isLoading: false,
        clearPendingEmail: true,
      );
      return true;
    } catch (error, stackTrace) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _formatError(error, stackTrace, 'verifyEmail'),
      );
      return false;
    }
  }

  Future<bool> resendVerification({required String email}) async {
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      final message = await _repository.resendVerification(email: email);
      state = state.copyWith(isLoading: false, infoMessage: message);
      return true;
    } catch (error, stackTrace) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _formatError(error, stackTrace, 'resendVerification'),
      );
      return false;
    }
  }

  Future<bool> loginWithEmail({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      final session = await _repository.loginWithEmail(
        email: email,
        password: password,
      );
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: session.user,
        isLoading: false,
        clearPendingEmail: true,
      );
      return true;
    } on AuthException catch (error) {
      final needsVerification = error.code == 'EMAIL_NOT_VERIFIED';
      state = state.copyWith(
        isLoading: false,
        errorMessage: error.message,
        pendingVerificationEmail: needsVerification
            ? email.trim().toLowerCase()
            : null,
      );
      return false;
    } catch (error, stackTrace) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _formatError(error, stackTrace, 'loginWithEmail'),
      );
      return false;
    }
  }

  Future<bool> loginWithGoogle() async {
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      final session = await _repository.loginWithGoogle();
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: session.user,
        isLoading: false,
        clearPendingEmail: true,
      );
      return true;
    } on AuthException catch (error) {
      if (error.code == 'GOOGLE_SIGN_IN_CANCELED') {
        state = state.copyWith(isLoading: false, clearError: true);
        return false;
      }
      state = state.copyWith(isLoading: false, errorMessage: error.message);
      return false;
    } catch (error, stackTrace) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _formatError(error, stackTrace, 'loginWithGoogle'),
      );
      return false;
    }
  }

  Future<bool> forgotPassword({required String email}) async {
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      final message = await _repository.forgotPassword(email: email);
      state = state.copyWith(isLoading: false, infoMessage: message);
      return true;
    } catch (error, stackTrace) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _formatError(error, stackTrace, 'forgotPassword'),
      );
      return false;
    }
  }

  Future<bool> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      final message = await _repository.resetPassword(
        email: email,
        otp: otp,
        newPassword: newPassword,
      );
      state = state.copyWith(isLoading: false, infoMessage: message);
      return true;
    } catch (error, stackTrace) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _formatError(error, stackTrace, 'resetPassword'),
      );
      return false;
    }
  }

  Future<bool> updateProfile({
    String? fullName,
    String? currentPassword,
    String? newPassword,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      final updatedUser = await _repository.updateProfile(
        fullName: fullName,
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      state = state.copyWith(
        user: updatedUser,
        isLoading: false,
        infoMessage: 'Profile updated successfully.',
      );
      return true;
    } catch (error, stackTrace) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _formatError(error, stackTrace, 'updateProfile'),
      );
      return false;
    }
  }

  Future<bool> hasSkippedLogin() => _repository.hasSkippedLogin();

  Future<void> markLoginSkipped() => _repository.markLoginSkipped();

  Future<void> logout({bool allDevices = false}) async {
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      if (allDevices) {
        await _repository.logoutAll();
      } else {
        await _repository.logout();
      }
    } finally {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearInfo: true);
  }

  void handleSessionExpired() {
    state = const AuthState(
      status: AuthStatus.unauthenticated,
      errorMessage: 'Your session expired. Please sign in again.',
    );
  }

  String _formatError(Object error, StackTrace stackTrace, String context) {
    if (error is AuthException) {
      return error.message;
    }
    ExceptionHandler.logError(error, stackTrace: stackTrace, context: context);
    return ExceptionHandler.getUserFriendlyMessage(error);
  }
}

final StateNotifierProvider<AuthViewModel, AuthState> authViewModelProvider =
    StateNotifierProvider<AuthViewModel, AuthState>((ref) {
      final viewModel = AuthViewModel(ref.watch(authRepositoryProvider));
      final subscription = ref
          .watch(authRemoteDataSourceProvider)
          .onSessionExpired
          .listen((_) {
            viewModel.handleSessionExpired();
          });
      ref.onDispose(subscription.cancel);
      return viewModel;
    });

/// Tracks whether the startup login prompt has already been handled for this session.
final StateProvider<bool> startupLoginPromptShownProvider = StateProvider<bool>(
  (ref) => false,
);

import 'package:flutter/foundation.dart';
import 'package:vitafolio/features/auth/domain/entities/auth_user.dart';

@immutable
class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresInSeconds,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final int expiresInSeconds;
  final AuthUser user;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      expiresInSeconds: (json['expiresInSeconds'] as num?)?.toInt() ?? 900,
      user: AuthUser.fromJson(json['user'] as Map<String, dynamic>),
    );
  }
}

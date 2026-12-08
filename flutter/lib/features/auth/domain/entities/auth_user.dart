import 'package:flutter/foundation.dart';

@immutable
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.fullName,
    this.avatarUrl,
    required this.emailVerified,
    required this.hasPassword,
    required this.providers,
  });

  final String id;
  final String email;
  final String fullName;
  final String? avatarUrl;
  final bool emailVerified;
  final bool hasPassword;
  final List<String> providers;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final rawProviders = json['providers'] as List<dynamic>? ?? const [];
    return AuthUser(
      id: json['id'] as String,
      email: json['email'] as String,
      fullName: json['fullName'] as String,
      avatarUrl: json['avatarUrl'] as String?,
      emailVerified: json['emailVerified'] as bool? ?? false,
      hasPassword: json['hasPassword'] as bool? ?? false,
      providers: rawProviders.map((e) => e.toString()).toList(),
    );
  }
}

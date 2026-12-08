import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vitafolio/features/auth/presentation/pages/login_page.dart';
import 'package:vitafolio/features/auth/presentation/providers/auth_providers.dart';

import 'auth_viewmodel_test.dart';

void main() {
  testWidgets('LoginPage renders email form and Google sign-in button', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        ],
        child: const MaterialApp(home: LoginPage()),
      ),
    );

    expect(find.text('Welcome back to Vitafolio'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Continue locally without an account'), findsOneWidget);
  });
}

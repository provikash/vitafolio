import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vitafolio/app/router.dart';
import 'package:vitafolio/core/widgets/app_logo.dart';
import 'package:vitafolio/features/auth/presentation/providers/auth_providers.dart';
import 'package:vitafolio/features/splash/view/splash_screen.dart';
import 'package:vitafolio/features/splash/widgets/loading_bar.dart';
import 'package:vitafolio/features/splash/widgets/splash_logo.dart';

import '../auth/auth_viewmodel_test.dart';

void main() {
  testWidgets('SplashScreen navigates to LoginPage on first launch when unauthenticated', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: AppRoutes.splash,
      routes: [
        GoRoute(
          path: AppRoutes.splash,
          name: 'splash',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: AppRoutes.login,
          name: 'login',
          builder: (context, state) => const Scaffold(
            body: Center(child: Text('Login Page Reached')),
          ),
        ),
        GoRoute(
          path: AppRoutes.home,
          name: 'home',
          builder: (context, state) => const Scaffold(
            body: Center(child: Text('Home Reached')),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );

    await tester.pump();
    expect(find.byType(SplashLogo), findsOneWidget);
    expect(find.byType(AppLogo), findsOneWidget);
    expect(find.byType(LoadingBar), findsOneWidget);
    expect(find.text('Preparing your workspace...'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Login Page Reached'), findsOneWidget);
  });

  testWidgets('SplashScreen skips login and goes directly to Home when skipped previously', (
    tester,
  ) async {
    final repo = FakeAuthRepository()..skippedLogin = true;
    final router = GoRouter(
      initialLocation: AppRoutes.splash,
      routes: [
        GoRoute(
          path: AppRoutes.splash,
          name: 'splash',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: AppRoutes.login,
          name: 'login',
          builder: (context, state) => const Scaffold(
            body: Center(child: Text('Login Page Reached')),
          ),
        ),
        GoRoute(
          path: AppRoutes.home,
          name: 'home',
          builder: (context, state) => const Scaffold(
            body: Center(child: Text('Home Reached')),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Home Reached'), findsOneWidget);
  });
}

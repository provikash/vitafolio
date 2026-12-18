import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vitafolio/core/widgets/app_logo.dart';
import 'package:vitafolio/features/auth/presentation/providers/auth_providers.dart';
import 'package:vitafolio/features/splash/view/splash_screen.dart';
import 'package:vitafolio/features/splash/widgets/loading_bar.dart';
import 'package:vitafolio/features/splash/widgets/splash_logo.dart';

import '../auth/auth_viewmodel_test.dart';

void main() {
  testWidgets('SplashScreen animates logo and loading bar then navigates home', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          name: 'splash',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: '/home',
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
    expect(find.text('Home Reached'), findsOneWidget);
  });
}

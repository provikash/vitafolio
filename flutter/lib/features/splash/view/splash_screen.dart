import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:vitafolio/app/router.dart';
import 'package:vitafolio/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:vitafolio/features/splash/view_model/splash_view_model.dart';
import 'package:vitafolio/features/splash/widgets/loading_bar.dart';
import 'package:vitafolio/features/splash/widgets/splash_logo.dart';

/// Splash screen displayed on app launch with animated logo and session routing.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _started = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _started) return;
      _started = true;
      _runStartup();
    });
  }

  Future<void> _runStartup() async {
    final authNotifier = ref.read(authViewModelProvider.notifier);
    final splashNotifier = ref.read(splashViewModelProvider.notifier);

    final results = await Future.wait([
      authNotifier.restoreSession().then((_) => authNotifier.hasSkippedLogin()),
      splashNotifier.start(),
    ]);

    if (!mounted) return;
    final hasSkipped = results[0] as bool;
    final isAuthenticated = ref.read(authViewModelProvider).isAuthenticated;

    if (isAuthenticated || hasSkipped) {
      context.goNamed('home');
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final splashState = ref.watch(splashViewModelProvider);

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            const Center(
              child: SplashLogo(),
            ),
            Positioned(
              bottom: 64,
              left: 0,
              right: 0,
              child: Center(
                child: splashState == SplashState.loading ||
                        splashState == SplashState.navigateToHome
                    ? const LoadingBar()
                    : const SizedBox.shrink(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

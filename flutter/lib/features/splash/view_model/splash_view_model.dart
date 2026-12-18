import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vitafolio/app/constants/app_constants.dart';

/// Represents the possible states of the splash screen.
enum SplashState {
  /// Initial state before startup begins.
  initial,

  /// Loading state during the splash delay.
  loading,

  /// Indicates the splash screen should navigate to home.
  navigateToHome,
}

/// ViewModel for the Splash screen.
///
/// Manages the startup flow: initial -> loading -> navigateToHome.
class SplashViewModel extends StateNotifier<SplashState> {
  SplashViewModel() : super(SplashState.initial);

  Future<void> start() async {
    if (state != SplashState.initial) return;
    state = SplashState.loading;

    final delay = Platform.environment.containsKey('FLUTTER_TEST')
        ? const Duration(milliseconds: 50)
        : AppConstants.splashDuration;
    await Future<void>.delayed(delay);

    if (mounted) {
      state = SplashState.navigateToHome;
    }
  }
}

/// Riverpod provider for [SplashViewModel].
final splashViewModelProvider =
    StateNotifierProvider<SplashViewModel, SplashState>((ref) {
      return SplashViewModel();
    });

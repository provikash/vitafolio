import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vitafolio/app/constants/app_spacing.dart';
import 'package:vitafolio/app/router.dart';
import 'package:vitafolio/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:vitafolio/features/auth/presentation/widgets/login_form_content.dart';

class LoginPage extends ConsumerWidget {
  const LoginPage({super.key});

  Future<void> _skipLogin(BuildContext context, WidgetRef ref) async {
    await ref.read(authViewModelProvider.notifier).markLoginSkipped();
    if (context.mounted) {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sign In'),
        leading: Navigator.of(context).canPop()
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
        actions: [
          TextButton(
            onPressed: () => unawaited(_skipLogin(context, ref)),
            child: const Text('Skip'),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: LoginFormContent(
                title: 'Welcome back to Vitafolio',
                subtitle: 'Sign in with your email or Google account.',
                continueLabel: 'Continue locally without an account',
                onLoginSuccess: () => context.go(AppRoutes.home),
                onContinueWithoutAccount: () =>
                    unawaited(_skipLogin(context, ref)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

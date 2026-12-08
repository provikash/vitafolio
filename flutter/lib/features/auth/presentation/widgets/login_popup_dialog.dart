import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vitafolio/app/constants/app_spacing.dart';
import 'package:vitafolio/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:vitafolio/features/auth/presentation/widgets/login_form_content.dart';

/// Dismissible modal login dialog shown on app launch when the user is not signed in.
class LoginPopupDialog extends ConsumerWidget {
  const LoginPopupDialog({super.key});

  void _closeDialog(BuildContext context, WidgetRef ref) {
    ref.read(authViewModelProvider.notifier).clearMessages();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading = ref.watch(
      authViewModelProvider.select((state) => state.isLoading),
    );

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.lg,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.lg,
              ),
              child: LoginFormContent(
                title: 'Welcome to Vitafolio',
                subtitle: 'Sign in with your email or Google account.',
                continueLabel: 'Continue without account',
                showLogo: false,
                onLoginSuccess: () => Navigator.of(context).pop(),
                onContinueWithoutAccount: () => _closeDialog(context, ref),
                beforeNavigateAway: () => Navigator.of(context).pop(),
              ),
            ),
            Positioned(
              top: AppSpacing.xs,
              right: AppSpacing.xs,
              child: IconButton(
                onPressed: isLoading ? null : () => _closeDialog(context, ref),
                icon: const Icon(Icons.close),
                tooltip: 'Close',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

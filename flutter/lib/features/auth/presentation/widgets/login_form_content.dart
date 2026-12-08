import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vitafolio/app/constants/app_spacing.dart';
import 'package:vitafolio/app/router.dart';
import 'package:vitafolio/core/security/input_validator.dart';
import 'package:vitafolio/core/widgets/app_logo.dart';
import 'package:vitafolio/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:vitafolio/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:vitafolio/shared/widgets/buttons/primary_button.dart';

/// Shared login form content used by both [LoginPage] and [LoginPopupDialog].
class LoginFormContent extends ConsumerStatefulWidget {
  const LoginFormContent({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onLoginSuccess,
    required this.onContinueWithoutAccount,
    this.continueLabel = 'Continue locally without an account',
    this.beforeNavigateAway,
    this.showLogo = true,
  });

  final String title;
  final String subtitle;
  final String continueLabel;
  final VoidCallback onLoginSuccess;
  final VoidCallback onContinueWithoutAccount;
  final VoidCallback? beforeNavigateAway;
  final bool showLogo;

  @override
  ConsumerState<LoginFormContent> createState() => _LoginFormContentState();
}

class _LoginFormContentState extends ConsumerState<LoginFormContent> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final success = await ref
        .read(authViewModelProvider.notifier)
        .loginWithEmail(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
    if (success && mounted) {
      widget.onLoginSuccess();
    }
  }

  Future<void> _signInWithGoogle() async {
    final success = await ref
        .read(authViewModelProvider.notifier)
        .loginWithGoogle();
    if (success && mounted) {
      widget.onLoginSuccess();
    }
  }

  void _pushRoute(String route, {Object? extra}) {
    final router = GoRouter.of(context);
    widget.beforeNavigateAway?.call();
    router.push(route, extra: extra);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authViewModelProvider);
    final theme = Theme.of(context);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.showLogo) ...[
            const Center(
              child: AppLogo(width: 56, height: 56, fit: BoxFit.contain),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Text(
            widget.title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            widget.subtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          if (authState.errorMessage != null) ...[
            AuthStatusBanner(message: authState.errorMessage!),
            if (authState.pendingVerificationEmail != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    _pushRoute(
                      AppRoutes.verifyEmail,
                      extra: authState.pendingVerificationEmail,
                    );
                  },
                  child: const Text('Verify email now'),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
          ],
          if (authState.infoMessage != null) ...[
            AuthStatusBanner(
              message: authState.infoMessage!,
              isError: false,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: (v) => InputValidator.validateEmail(v, required: true),
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            onFieldSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (v) =>
                InputValidator.validatePassword(v, isLogin: true),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: authState.isLoading
                  ? null
                  : () {
                      ref.read(authViewModelProvider.notifier).clearMessages();
                      _pushRoute(AppRoutes.forgotPassword);
                    },
              child: const Text('Forgot password?'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          PrimaryButton(
            label: 'Sign In',
            isLoading: authState.isLoading,
            onPressed: _submit,
          ),
          const SizedBox(height: AppSpacing.lg),
          const AuthDivider(),
          const SizedBox(height: AppSpacing.lg),
          GoogleSignInButton(
            isLoading: authState.isLoading,
            onPressed: _signInWithGoogle,
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                "Don't have an account?",
                style: theme.textTheme.bodyMedium,
              ),
              TextButton(
                onPressed: authState.isLoading
                    ? null
                    : () {
                        ref.read(authViewModelProvider.notifier).clearMessages();
                        _pushRoute(AppRoutes.register);
                      },
                child: const Text('Sign Up'),
              ),
            ],
          ),
          TextButton(
            onPressed: authState.isLoading
                ? null
                : widget.onContinueWithoutAccount,
            child: Text(widget.continueLabel),
          ),
        ],
      ),
    );
  }
}

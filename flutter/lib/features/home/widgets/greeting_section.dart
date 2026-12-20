import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vitafolio/app/constants/app_spacing.dart';
import 'package:vitafolio/app/router.dart';
import 'package:vitafolio/features/auth/presentation/viewmodels/auth_viewmodel.dart';

class GreetingSection extends ConsumerWidget {
  const GreetingSection({
    super.key,
    this.profileButtonKey,
  });

  final Key? profileButtonKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final authState = ref.watch(authViewModelProvider);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          // App Title & Tagline
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Vitafolio',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                    height: 1.1,
                    letterSpacing: -0.5,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Build Professional Resumes',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          // Profile / Account Button
          IconButton.filledTonal(
            key: profileButtonKey,
            onPressed: () => context.push(AppRoutes.account),
            icon: Icon(
              authState.isAuthenticated
                  ? Icons.account_circle
                  : Icons.account_circle_outlined,
              size: 20,
            ),
            tooltip: authState.isAuthenticated
                ? 'Account (${authState.user!.fullName})'
                : 'Account',
            style: IconButton.styleFrom(
              backgroundColor: theme.colorScheme.surfaceContainerHigh,
              foregroundColor: authState.isAuthenticated
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurfaceVariant,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

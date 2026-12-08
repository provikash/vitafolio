import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vitafolio/app/constants/app_spacing.dart';
import 'package:vitafolio/app/router.dart';
import 'package:vitafolio/core/theme/theme_provider.dart';
import 'package:vitafolio/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:vitafolio/shared/widgets/buttons/primary_button.dart';

class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authViewModelProvider);
    final user = authState.user;
    final theme = Theme.of(context);

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Account')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    children: [
                      Icon(
                        Icons.account_circle_outlined,
                        size: 64,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Not signed in',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Sign in with email or Google to manage your Vitafolio account.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      PrimaryButton(
                        label: 'Sign In',
                        onPressed: () => context.push(AppRoutes.login),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const _ThemeToggleCard(),
            ],
          ),
        ),
      );
    }

    final initials = user.fullName.trim().isNotEmpty
        ? user.fullName.trim()[0].toUpperCase()
        : 'V';

    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundImage: user.avatarUrl != null
                          ? NetworkImage(user.avatarUrl!)
                          : null,
                      child: user.avatarUrl == null
                          ? Text(
                              initials,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.fullName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user.email,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Wrap(
                            spacing: AppSpacing.xs,
                            children: [
                              if (user.emailVerified)
                                const Chip(
                                  label: Text('Verified'),
                                  visualDensity: VisualDensity.compact,
                                ),
                              if (user.hasPassword)
                                const Chip(
                                  label: Text('Email & Password'),
                                  visualDensity: VisualDensity.compact,
                                ),
                              for (final provider in user.providers)
                                Chip(
                                  label: Text(
                                    provider[0].toUpperCase() +
                                        provider.substring(1),
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const _ThemeToggleCard(),
            const SizedBox(height: AppSpacing.xl),
            OutlinedButton.icon(
              onPressed: authState.isLoading
                  ? null
                  : () async {
                      await ref.read(authViewModelProvider.notifier).logout();
                      if (context.mounted) {
                        context.go(AppRoutes.home);
                      }
                    },
              icon: const Icon(Icons.logout),
              label: const Text('Sign Out'),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton.icon(
              onPressed: authState.isLoading
                  ? null
                  : () async {
                      await ref
                          .read(authViewModelProvider.notifier)
                          .logout(allDevices: true);
                      if (context.mounted) {
                        context.go(AppRoutes.home);
                      }
                    },
              icon: Icon(
                Icons.devices_outlined,
                color: theme.colorScheme.error,
              ),
              label: Text(
                'Sign Out From All Devices',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeToggleCard extends ConsumerWidget {
  const _ThemeToggleCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final themeMode = ref.watch(themeModeProvider);

    return Card(
      child: SwitchListTile(
        secondary: Icon(
          isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
          color: theme.colorScheme.primary,
        ),
        title: const Text('Dark Mode'),
        subtitle: Text(
          themeMode == ThemeMode.system
              ? 'Following system (${isDark ? 'Dark' : 'Light'})'
              : (isDark ? 'Dark theme enabled' : 'Light theme enabled'),
        ),
        value: isDark,
        onChanged: (_) {
          ref.read(themeModeProvider.notifier).toggleTheme(theme.brightness);
        },
      ),
    );
  }
}

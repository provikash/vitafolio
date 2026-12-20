import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vitafolio/app/constants/app_spacing.dart';
import 'package:vitafolio/app/router.dart';
import 'package:vitafolio/core/bugs/bug_report_service.dart';
import 'package:vitafolio/core/security/input_validator.dart';
import 'package:vitafolio/core/theme/theme_provider.dart';
import 'package:vitafolio/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:vitafolio/features/auth/presentation/widgets/auth_widgets.dart';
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
              const SizedBox(height: AppSpacing.md),
              const _BugReportCard(),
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
            _EditProfileCard(
              initialName: user.fullName,
              hasPassword: user.hasPassword,
            ),
            const SizedBox(height: AppSpacing.md),
            const _ThemeToggleCard(),
            const SizedBox(height: AppSpacing.md),
            _BugReportCard(userEmail: user.email),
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

class _EditProfileCard extends ConsumerStatefulWidget {
  const _EditProfileCard({
    required this.initialName,
    required this.hasPassword,
  });

  final String initialName;
  final bool hasPassword;

  @override
  ConsumerState<_EditProfileCard> createState() => _EditProfileCardState();
}

class _EditProfileCardState extends ConsumerState<_EditProfileCard> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  bool _showPasswordFields = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
  }

  @override
  void didUpdateWidget(covariant _EditProfileCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialName != widget.initialName &&
        _nameController.text == oldWidget.initialName) {
      _nameController.text = widget.initialName;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final ok = await ref.read(authViewModelProvider.notifier).updateProfile(
          fullName: _nameController.text.trim(),
          currentPassword: _showPasswordFields && widget.hasPassword
              ? _currentPasswordController.text
              : null,
          newPassword: _showPasswordFields &&
                  _newPasswordController.text.isNotEmpty
              ? _newPasswordController.text
              : null,
        );

    if (ok && mounted) {
      _currentPasswordController.clear();
      _newPasswordController.clear();
      setState(() => _showPasswordFields = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authViewModelProvider);
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.manage_accounts_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'Edit Account Details',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (authState.errorMessage != null) ...[
                AuthStatusBanner(message: authState.errorMessage!),
                const SizedBox(height: AppSpacing.md),
              ],
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) => InputValidator.validateName(
                  v,
                  fieldName: 'Full name',
                  maxLength: 80,
                ),
              ),
              if (widget.hasPassword) ...[
                const SizedBox(height: AppSpacing.xs),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(
                      () => _showPasswordFields = !_showPasswordFields,
                    ),
                    icon: Icon(
                      _showPasswordFields
                          ? Icons.expand_less
                          : Icons.lock_reset_outlined,
                      size: 18,
                    ),
                    label: Text(
                      _showPasswordFields
                          ? 'Hide password fields'
                          : 'Change password',
                    ),
                  ),
                ),
                if (_showPasswordFields) ...[
                  TextFormField(
                    controller: _currentPasswordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Current Password',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                    validator: (v) {
                      if (_newPasswordController.text.isNotEmpty &&
                          (v == null || v.isEmpty)) {
                        return 'Current password is required.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _newPasswordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'New Password',
                      prefixIcon: Icon(Icons.lock_reset),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return null;
                      return InputValidator.validatePassword(v);
                    },
                  ),
                ],
              ],
              const SizedBox(height: AppSpacing.md),
              PrimaryButton(
                label: 'Save Profile Changes',
                isLoading: authState.isLoading,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BugReportCard extends StatelessWidget {
  const _BugReportCard({this.userEmail});

  final String? userEmail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        leading: Icon(
          Icons.bug_report_outlined,
          color: theme.colorScheme.primary,
        ),
        title: const Text('Report a Bug'),
        subtitle: const Text('Send an issue report to the Vitafolio team'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _showBugReportDialog(context),
      ),
    );
  }

  Future<void> _showBugReportDialog(BuildContext context) async {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    String severity = 'medium';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Report a Bug'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Title *',
                    hintText: 'Brief summary of the issue',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: severity,
                  decoration: const InputDecoration(labelText: 'Severity'),
                  items: const [
                    DropdownMenuItem(value: 'low', child: Text('Low')),
                    DropdownMenuItem(value: 'medium', child: Text('Medium')),
                    DropdownMenuItem(value: 'high', child: Text('High')),
                    DropdownMenuItem(value: 'critical', child: Text('Critical')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => severity = v);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: descController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Description *',
                    hintText: 'What happened and how to reproduce it?',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final title = titleController.text.trim();
                final desc = descController.text.trim();
                if (title.isEmpty || desc.isEmpty) return;

                Navigator.of(dialogContext).pop();
                final sent = await BugReportService.instance.reportError(
                  desc,
                  title: title,
                  severity: severity,
                  source: 'user',
                  context: 'AccountPage',
                  userEmail: userEmail,
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        sent
                            ? 'Bug report sent to Super Admin panel.'
                            : 'Saved offline — will send automatically when online.',
                      ),
                    ),
                  );
                }
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
    titleController.dispose();
    descController.dispose();
  }
}

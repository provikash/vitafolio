import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:vitafolio/app/constants/app_spacing.dart';
import 'package:vitafolio/app/constants/app_strings.dart';
import 'package:vitafolio/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:vitafolio/features/auth/presentation/widgets/login_popup_dialog.dart';
import 'package:vitafolio/features/home/view_model/home_view_model.dart';
import 'package:vitafolio/features/home/widgets/create_resume_bottom_sheet.dart';
import 'package:vitafolio/features/home/widgets/dashboard_header.dart';
import 'package:vitafolio/features/home/widgets/horizontal_template_selector.dart';
import 'package:vitafolio/features/home/widgets/resume_list.dart';
import 'package:vitafolio/features/home/widgets/search_bar.dart';
import 'package:vitafolio/features/home/widgets/section_title.dart';
import 'package:vitafolio/shared/widgets/buttons/primary_button.dart';
import 'package:vitafolio/shared/widgets/empty_states/empty_state.dart';
import 'package:vitafolio/shared/widgets/loaders/loading_indicator.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authState = ref.read(authViewModelProvider);
      if (authState.status == AuthStatus.initial) {
        unawaited(ref.read(authViewModelProvider.notifier).restoreSession());
      } else {
        _handleAuthState(authState);
      }
    });
  }

  void _handleAuthState(AuthState authState) {
    if (!mounted) return;
    if (authState.status == AuthStatus.authenticated) {
      if (!ref.read(startupLoginPromptShownProvider)) {
        ref.read(startupLoginPromptShownProvider.notifier).state = true;
      }
      return;
    }

    if (authState.status != AuthStatus.unauthenticated) return;
    if (ref.read(startupLoginPromptShownProvider)) return;

    ref.read(startupLoginPromptShownProvider.notifier).state = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (_) => const LoginPopupDialog(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authViewModelProvider, (_, next) {
      _handleAuthState(next);
    });

    final isLoading = ref.watch(
      homeViewModelProvider.select((s) => s.isLoading),
    );
    final isError = ref.watch(homeViewModelProvider.select((s) => s.isError));
    final errorMessage = ref.watch(
      homeViewModelProvider.select((s) => s.errorMessage),
    );

    return Scaffold(
      body: SafeArea(
        child: isLoading
            ? _buildLoadingState()
            : isError
            ? _buildErrorState(context, ref, errorMessage)
            : _buildContent(context, ref),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (context) => const CreateResumeBottomSheet(),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text(AppStrings.createResume),
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(child: LoadingIndicator());
  }

  Widget _buildErrorState(BuildContext context, WidgetRef ref, String? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              AppStrings.somethingWentWrong,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              error ?? AppStrings.failedToLoadResumes,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            PrimaryButton(
              label: AppStrings.retry,
              onPressed: () {
                ref.read(homeViewModelProvider.notifier).loadResumes();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref) {
    final resumesEmpty = ref.watch(
      homeViewModelProvider.select((s) => s.resumes.isEmpty),
    );
    final filteredResumesEmpty = ref.watch(
      homeViewModelProvider.select((s) => s.filteredResumes.isEmpty),
    );

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(homeViewModelProvider.notifier).refreshResumes(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DashboardHeader(),
            const HomeSearchBar(),
            const SizedBox(height: AppSpacing.sm),
            const HorizontalTemplateSelector(),
            const SizedBox(height: AppSpacing.md),
            const SectionTitle(title: AppStrings.recentResumes),
            if (resumesEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                child: EmptyState(
                  icon: Icons.article_outlined,
                  title: 'Create Your First Resume',
                  description:
                      'Build a professional, job-ready resume in minutes with our ATS-friendly templates.',
                  primaryActionLabel: AppStrings.createResume,
                  onPrimaryAction: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (context) => const CreateResumeBottomSheet(),
                    );
                  },
                ),
              )
            else if (filteredResumesEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                child: EmptyState(
                  icon: Icons.search_off_outlined,
                  title: AppStrings.noResumesFound,
                  description: 'Try adjusting your search terms.',
                ),
              )
            else
              const ResumeList(),
            // Bottom spacing for FAB
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }
}

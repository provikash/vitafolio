import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:vitafolio/app/constants/app_spacing.dart';
import 'package:vitafolio/app/constants/app_strings.dart';
import 'package:vitafolio/app/router.dart';
import 'package:vitafolio/core/templates/repository/template_repository.dart';
import 'package:vitafolio/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:vitafolio/features/auth/presentation/widgets/login_popup_dialog.dart';
import 'package:vitafolio/features/home/view_model/home_view_model.dart';
import 'package:vitafolio/features/home/widgets/create_resume_bottom_sheet.dart';
import 'package:vitafolio/features/home/widgets/dashboard_header.dart';
import 'package:vitafolio/features/home/widgets/horizontal_template_selector.dart';
import 'package:vitafolio/features/home/widgets/resume_list.dart';
import 'package:vitafolio/features/home/widgets/search_bar.dart';
import 'package:vitafolio/features/home/widgets/section_title.dart';
import 'package:vitafolio/features/tutorial/tutorial_controller.dart';
import 'package:vitafolio/features/tutorial/tutorial_overlay.dart';
import 'package:vitafolio/features/tutorial/tutorial_step.dart';
import 'package:vitafolio/shared/widgets/buttons/primary_button.dart';
import 'package:vitafolio/shared/widgets/empty_states/empty_state.dart';
import 'package:vitafolio/shared/widgets/loaders/loading_indicator.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final GlobalKey _profileKey = GlobalKey();
  final GlobalKey _helpKey = GlobalKey();
  final GlobalKey _searchKey = GlobalKey();
  final GlobalKey _templatesKey = GlobalKey();
  final GlobalKey _recentKey = GlobalKey();
  final GlobalKey _createFabKey = GlobalKey();

  bool _tutorialAutoChecked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(templatesProvider.notifier).loadOfflineAndSync());
      final authState = ref.read(authViewModelProvider);
      if (authState.status == AuthStatus.initial) {
        unawaited(ref.read(authViewModelProvider.notifier).restoreSession());
      } else {
        _handleAuthState(authState);
      }
    });
  }

  List<TutorialStep> _buildTutorialSteps() {
    return [
      TutorialStep(
        id: 'profile',
        targetKey: _profileKey,
        heading: 'Account, Dark Mode & Bug Reports',
        description:
            'Tap your profile icon to sign in, switch between Light and Dark themes, or report any issue directly to the team.',
        icon: Icons.account_circle_outlined,
        padding: const EdgeInsets.all(6),
        borderRadius: 14,
      ),
      TutorialStep(
        id: 'search',
        targetKey: _searchKey,
        heading: 'Search Your Resumes',
        description:
            'Quickly filter saved resumes by title or job role as your portfolio grows.',
        icon: Icons.search,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        borderRadius: 16,
      ),
      TutorialStep(
        id: 'templates',
        targetKey: _templatesKey,
        heading: 'Preview & Build from Templates',
        description:
            'Browse ATS-friendly and admin-synced offline templates. Tap the eye icon to preview full-screen, or tap a card to start building.',
        icon: Icons.style_outlined,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        borderRadius: 16,
      ),
      TutorialStep(
        id: 'recent',
        targetKey: _recentKey,
        heading: 'Manage Recent Resumes',
        description:
            'Open, duplicate, rename, or export any saved resume as a PDF or DOCX anytime—even offline.',
        icon: Icons.article_outlined,
        padding: const EdgeInsets.all(6),
        borderRadius: 16,
      ),
      TutorialStep(
        id: 'create_fab',
        targetKey: _createFabKey,
        heading: 'Create or Upload a Resume',
        description:
            'Start a new resume step-by-step from scratch, or upload an existing PDF/DOCX to auto-fill your details.',
        icon: Icons.add_circle_outline,
        padding: const EdgeInsets.all(8),
        borderRadius: 20,
      ),
      TutorialStep(
        id: 'help',
        targetKey: _helpKey,
        heading: 'Replay Tutorial Anytime',
        description:
            'Need a refresher later? Tap this help button whenever you want to replay the interactive walkthrough.',
        icon: Icons.help_outline,
        padding: const EdgeInsets.all(6),
        borderRadius: 14,
      ),
    ];
  }

  void _startTutorial() {
    ref.read(tutorialControllerProvider.notifier).start(_buildTutorialSteps());
  }

  Future<void> _maybeAutoStartTutorial() async {
    if (_tutorialAutoChecked || !mounted) return;
    _tutorialAutoChecked = true;
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;

    final completed =
        await ref.read(tutorialControllerProvider.notifier).hasCompletedTutorial();
    if (!completed && mounted) {
      _startTutorial();
    }
  }

  void _handleAuthState(AuthState authState) {
    if (!mounted) return;
    if (authState.status == AuthStatus.authenticated) {
      if (!ref.read(startupLoginPromptShownProvider)) {
        ref.read(startupLoginPromptShownProvider.notifier).state = true;
      }
      unawaited(_maybeAutoStartTutorial());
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
      ).then((_) {
        if (mounted) {
          unawaited(_maybeAutoStartTutorial());
        }
      });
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

    return Stack(
      children: [
        Scaffold(
          body: SafeArea(
            child: isLoading
                ? _buildLoadingState()
                : isError
                ? _buildErrorState(context, ref, errorMessage)
                : _buildContent(context, ref),
          ),
          floatingActionButton: FloatingActionButton.extended(
            key: _createFabKey,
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
        ),
        const TutorialOverlay(),
      ],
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
      onRefresh: () async {
        await Future.wait([
          ref.read(homeViewModelProvider.notifier).refreshResumes(),
          ref.read(templatesProvider.notifier).loadOfflineAndSync(),
        ]);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DashboardHeader(
              profileButtonKey: _profileKey,
              helpButtonKey: _helpKey,
              onStartTutorial: _startTutorial,
            ),
            HomeSearchBar(key: _searchKey),
            const SizedBox(height: AppSpacing.sm),
            SectionTitle(
              title: AppStrings.recentResumes,
              actionLabel: 'View All',
              onActionTap: () => context.push(AppRoutes.allResumes),
            ),
            KeyedSubtree(
              key: _recentKey,
              child: resumesEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xxl,
                      ),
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
                            builder: (context) =>
                                const CreateResumeBottomSheet(),
                          );
                        },
                      ),
                    )
                  : filteredResumesEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                      child: EmptyState(
                        icon: Icons.search_off_outlined,
                        title: AppStrings.noResumesFound,
                        description: 'Try adjusting your search terms.',
                      ),
                    )
                  : const ResumeList(),
            ),
            const SizedBox(height: AppSpacing.lg),
            HorizontalTemplateSelector(key: _templatesKey),
            // Bottom spacing for FAB
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }
}

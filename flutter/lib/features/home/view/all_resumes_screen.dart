import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vitafolio/app/constants/app_spacing.dart';
import 'package:vitafolio/app/constants/app_strings.dart';
import 'package:vitafolio/app/router.dart';
import 'package:vitafolio/core/templates/repository/template_repository.dart';
import 'package:vitafolio/core/templates/widgets/template_preview_image.dart';
import 'package:vitafolio/features/home/view_model/home_view_model.dart';
import 'package:vitafolio/features/home/widgets/create_resume_bottom_sheet.dart';
import 'package:vitafolio/features/home/widgets/resume_card_menu.dart';
import 'package:vitafolio/features/resume/domain/entities/resume.dart';
import 'package:vitafolio/features/resume/presentation/providers/resume_domain_providers.dart';
import 'package:vitafolio/shared/widgets/cards/resume_card.dart';
import 'package:vitafolio/shared/widgets/empty_states/empty_state.dart';
import 'package:vitafolio/shared/widgets/inputs/search_field.dart';

/// Displays all saved/generated resumes with a search bar and resume thumbnails.
class AllResumesScreen extends ConsumerStatefulWidget {
  const AllResumesScreen({super.key});

  @override
  ConsumerState<AllResumesScreen> createState() => _AllResumesScreenState();
}

class _AllResumesScreenState extends ConsumerState<AllResumesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openResume(Resume resume) {
    ref.read(activeResumeIdProvider.notifier).state = resume.id;
    context.push(AppRoutes.preview);
  }

  @override
  Widget build(BuildContext context) {
    final resumes = ref.watch(homeViewModelProvider.select((s) => s.resumes));
    final templates = ref.watch(templatesProvider);
    final templateRepo = TemplateRepository();

    final normalizedQuery = _query.trim().toLowerCase();
    final filtered = normalizedQuery.isEmpty
        ? resumes
        : resumes.where((resume) {
            final title = resume.title.toLowerCase();
            final jobTitle = (resume.personalDetails?.jobTitle ?? '').toLowerCase();
            final fullName = (resume.personalDetails?.fullName ?? '').toLowerCase();
            final templateName = templateRepo
                .getTemplate(resume.selectedTemplateId.value)
                .name
                .toLowerCase();
            return title.contains(normalizedQuery) ||
                jobTitle.contains(normalizedQuery) ||
                fullName.contains(normalizedQuery) ||
                templateName.contains(normalizedQuery);
          }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Resumes'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: SearchField(
                hintText: AppStrings.searchResumes,
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                onClear: () {
                  _searchController.clear();
                  setState(() => _query = '');
                },
              ),
            ),
            Expanded(
              child: resumes.isEmpty
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                      child: EmptyState(
                        icon: Icons.article_outlined,
                        title: 'No Resumes Yet',
                        description:
                            'Create your first professional resume to see it here.',
                        primaryActionLabel: AppStrings.createResume,
                        onPrimaryAction: () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (_) => const CreateResumeBottomSheet(),
                          );
                        },
                      ),
                    )
                  : filtered.isEmpty
                  ? const SingleChildScrollView(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                      child: EmptyState(
                        icon: Icons.search_off_outlined,
                        title: AppStrings.noResumesFound,
                        description: 'Try adjusting your search terms.',
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => ref
                          .read(homeViewModelProvider.notifier)
                          .refreshResumes(),
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.xs,
                          AppSpacing.lg,
                          AppSpacing.xxxl,
                        ),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final resume = filtered[index];
                          final template = templates.firstWhere(
                            (t) => t.id == resume.selectedTemplateId.value,
                            orElse: () => templateRepo.getTemplate(
                              resume.selectedTemplateId.value,
                            ),
                          );
                          final jobTitle = resume.personalDetails?.jobTitle;
                          final hasJobTitle =
                              jobTitle != null && jobTitle.trim().isNotEmpty;
                          final displayTitle = (resume.title.isNotEmpty &&
                                  resume.title != 'Untitled Resume')
                              ? resume.title
                              : (hasJobTitle
                                  ? jobTitle.trim()
                                  : (resume.title.isNotEmpty
                                      ? resume.title
                                      : 'Untitled Resume'));

                          return ResumeCard(
                            title: displayTitle,
                            professionalTitle: jobTitle ?? '',
                            lastUpdated: resume.updatedAt
                                .toIso8601String()
                                .split('T')
                                .first,
                            templateName: template.name,
                            thumbnail: TemplatePreviewImage(
                              template: template,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const Icon(Icons.description_rounded),
                            ),
                            onTap: () => _openResume(resume),
                            trailing: ResumeCardMenu(resume: resume),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

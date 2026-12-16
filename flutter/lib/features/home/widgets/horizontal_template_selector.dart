import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:vitafolio/app/constants/app_spacing.dart';
import 'package:vitafolio/app/router.dart';
import 'package:vitafolio/core/templates/models/resume_template.dart';
import 'package:vitafolio/core/templates/repository/template_repository.dart';
import 'package:vitafolio/features/editor/view_model/editor_view_model.dart';
import 'package:vitafolio/features/preview/view_model/preview_view_model.dart';
import 'package:vitafolio/features/resume/domain/entities/resume.dart';
import 'package:vitafolio/features/resume/domain/value_objects/resume_id.dart';
import 'package:vitafolio/features/resume/domain/value_objects/template_id.dart';
import 'package:vitafolio/features/resume/presentation/providers/resume_domain_providers.dart';
import 'package:vitafolio/features/template_selection/presentation/widgets/template_preview_dialog.dart';
import 'package:vitafolio/features/workflow/view_model/workflow_view_model.dart';

class HorizontalTemplateSelector extends ConsumerWidget {
  const HorizontalTemplateSelector({super.key});

  Future<void> _startWithTemplate(
    BuildContext context,
    WidgetRef ref,
    ResumeTemplate template,
  ) async {
    ref.read(editorViewModelProvider.notifier).resetState();
    ref.read(workflowViewModelProvider.notifier).createNewResume();
    ref.read(workflowViewModelProvider.notifier).selectTemplate(template.id);

    final newResume = Resume(
      id: const ResumeId(''),
      title: 'Untitled Resume',
      selectedTemplateId: TemplateId(template.id),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final createdResume = await ref
        .read(createResumeUseCaseProvider)
        .call(newResume);
    ref.read(activeResumeIdProvider.notifier).state = createdResume.id;
    ref.read(previewViewModelProvider.notifier).loadActiveResume(null);

    if (context.mounted) {
      context.push(AppRoutes.personal);
    }
  }

  void _openPreview(
    BuildContext context,
    WidgetRef ref,
    ResumeTemplate template,
  ) {
    showDialog<void>(
      context: context,
      builder: (_) => TemplatePreviewDialog(
        template: template,
        isSelected: false,
        onSelect: () => _startWithTemplate(context, ref, template),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final templates = TemplateRepository().getTemplates();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Choose Template',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () => context.push(AppRoutes.templates),
                child: const Text('View All'),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          height: 236,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            itemCount: templates.length,
            itemBuilder: (context, index) {
              final template = templates[index];
              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.md),
                child: SizedBox(
                  width: 152,
                  child: Material(
                    color: colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => _startWithTemplate(context, ref, template),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusCard,
                          ),
                          border: Border.all(
                            color: colorScheme.outlineVariant.withValues(
                              alpha: 0.7,
                            ),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Stack(
                                children: [
                                  Container(
                                    width: double.infinity,
                                    height: double.infinity,
                                    color: template.accentColor.withValues(
                                      alpha: 0.06,
                                    ),
                                    padding: const EdgeInsets.all(6),
                                    child: Image.asset(
                                      template.previewAsset,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, _, _) => Center(
                                        child: Icon(
                                          Icons.description_outlined,
                                          size: 32,
                                          color: template.accentColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 6,
                                    left: 6,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colorScheme.secondaryContainer,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        'ATS ${template.atsRating}/5',
                                        style: textTheme.labelSmall?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 10,
                                          color: colorScheme.onSecondaryContainer,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 4,
                                    right: 4,
                                    child: Material(
                                      color: colorScheme.surface.withValues(
                                        alpha: 0.9,
                                      ),
                                      shape: const CircleBorder(),
                                      child: InkWell(
                                        customBorder: const CircleBorder(),
                                        onTap: () => _openPreview(
                                          context,
                                          ref,
                                          template,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.all(5),
                                          child: Icon(
                                            Icons.visibility_outlined,
                                            size: 16,
                                            color: colorScheme.onSurface,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.sm,
                                AppSpacing.xs,
                                AppSpacing.sm,
                                AppSpacing.sm,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    template.name,
                                    style: textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    template.category.label,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                      fontSize: 11,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

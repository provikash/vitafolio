import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:vitafolio/app/constants/app_spacing.dart';
import 'package:vitafolio/app/constants/app_strings.dart';
import 'package:vitafolio/core/data/degree_data.dart';
import 'package:vitafolio/features/personal_details/presentation/widgets/hybrid_search_dropdown.dart';
import 'package:vitafolio/features/workflow/view_model/workflow_view_model.dart';
import 'package:vitafolio/shared/widgets/buttons/icon_button.dart';
import 'package:vitafolio/shared/widgets/buttons/secondary_button.dart';
import 'package:vitafolio/shared/widgets/inputs/app_text_field.dart';
import 'package:vitafolio/shared/widgets/inputs/date_picker_field.dart';
import 'package:vitafolio/features/editor/widgets/editor_section.dart';

class EducationSection extends ConsumerWidget {
  const EducationSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final educationLength = ref.watch(
      workflowViewModelProvider.select((state) => state.education.length),
    );

    return EditorSection(
      title: 'Education',
      trailing: SecondaryButton(
        label: AppStrings.addEducation,
        icon: Icons.add,
        onPressed: () =>
            ref.read(workflowViewModelProvider.notifier).addEducation(),
      ),
      child: Column(
        children: [
          for (var index = 0; index < educationLength; index++) ...[
            _EducationCard(
              key: ValueKey(
                ref.watch(
                  workflowViewModelProvider.select(
                    (s) => s.education[index].id,
                  ),
                ),
              ),
              index: index,
            ),
            if (index < educationLength - 1)
              const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    );
  }
}

class _EducationCard extends ConsumerWidget {
  final int index;

  const _EducationCard({super.key, required this.index});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(
      workflowViewModelProvider.select((state) => state.education[index]),
    );
    final notifier = ref.read(workflowViewModelProvider.notifier);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Education ${index + 1}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                AppIconButton(
                  icon: Icons.delete_outline,
                  color: Theme.of(context).colorScheme.error,
                  tooltip: 'Delete item',
                  onPressed: () => notifier.removeEducation(index),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            HybridSearchDropdown(
              label: 'School *',
              hintText: 'Select or enter school / university',
              prefixIcon: Icons.account_balance_outlined,
              initialValue: item.school,
              items: kGlobalInstitutionCatalogue,
              onChanged: (value) =>
                  notifier.updateEducation(index, item.copyWith(school: value)),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'School name is required'
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
            HybridSearchDropdown(
              label: 'Degree',
              hintText: 'Select or enter degree',
              prefixIcon: Icons.school_outlined,
              initialValue: item.degree,
              items: kGlobalDegreeCatalogue,
              onChanged: (value) =>
                  notifier.updateEducation(index, item.copyWith(degree: value)),
            ),
            const SizedBox(height: AppSpacing.md),
            HybridSearchDropdown(
              label: 'Field of Study',
              hintText: 'Select or enter field of study',
              prefixIcon: Icons.auto_stories_outlined,
              initialValue: item.fieldOfStudy,
              items: kGlobalFieldOfStudyCatalogue,
              onChanged: (value) => notifier.updateEducation(
                index,
                item.copyWith(fieldOfStudy: value),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Grade / CGPA',
              initialValue: item.grade,
              onChanged: (value) =>
                  notifier.updateEducation(index, item.copyWith(grade: value)),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: DatePickerField(
                    label: 'Start Date',
                    initialValue: item.startDate
                        ?.toIso8601String()
                        .split('T')
                        .first,
                    onChanged: (value) => notifier.updateEducation(
                      index,
                      item.copyWith(startDate: DateTime.tryParse(value)),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: DatePickerField(
                    label: 'End Date',
                    initialValue: item.endDate
                        ?.toIso8601String()
                        .split('T')
                        .first,
                    onChanged: (value) => notifier.updateEducation(
                      index,
                      item.copyWith(endDate: DateTime.tryParse(value)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

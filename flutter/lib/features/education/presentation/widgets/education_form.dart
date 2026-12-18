import 'package:flutter/material.dart';
import 'package:vitafolio/app/constants/app_spacing.dart';
import 'package:vitafolio/core/data/degree_data.dart';
import 'package:vitafolio/features/personal_details/presentation/widgets/hybrid_search_dropdown.dart';

/// Form component containing Degree, Field of Study, Institution, and Grade fields.
class EducationForm extends StatelessWidget {
  final GlobalKey<FormState>? formKey;
  final TextEditingController degreeController;
  final TextEditingController fieldOfStudyController;
  final TextEditingController institutionController;
  final TextEditingController gradeController;

  const EducationForm({
    super.key,
    this.formKey,
    required this.degreeController,
    required this.fieldOfStudyController,
    required this.institutionController,
    required this.gradeController,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Degree Field * (Hybrid Dropdown)
          HybridSearchDropdown(
            label: 'Degree *',
            hintText: 'Select or enter degree (e.g. B.Tech)',
            prefixIcon: Icons.school_outlined,
            initialValue: degreeController.text.isNotEmpty
                ? degreeController.text
                : null,
            items: kGlobalDegreeCatalogue,
            onChanged: (value) {
              degreeController.text = value;
            },
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Degree is required';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),

          // Field of Study Field * (Hybrid Dropdown)
          HybridSearchDropdown(
            label: 'Field of Study *',
            hintText: 'Select or enter field of study',
            prefixIcon: Icons.auto_stories_outlined,
            initialValue: fieldOfStudyController.text.isNotEmpty
                ? fieldOfStudyController.text
                : null,
            items: kGlobalFieldOfStudyCatalogue,
            onChanged: (value) {
              fieldOfStudyController.text = value;
            },
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Field of study is required';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),

          // School / Institution Name Field * (Hybrid Dropdown)
          HybridSearchDropdown(
            label: 'Institution Name *',
            hintText: 'Select or enter school / university',
            prefixIcon: Icons.account_balance_outlined,
            initialValue: institutionController.text.isNotEmpty
                ? institutionController.text
                : null,
            items: kGlobalInstitutionCatalogue,
            onChanged: (value) {
              institutionController.text = value;
            },
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Institution name is required';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),

          // Grade / CGPA Field
          TextFormField(
            controller: gradeController,
            decoration: InputDecoration(
              labelText: 'Grade / CGPA',
              hintText: 'e.g. 8.6 CGPA or 92%',
              prefixIcon: const Icon(Icons.grade_outlined),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusTextField),
              ),
            ),
            textInputAction: TextInputAction.next,
          ),
        ],
      ),
    );
  }
}

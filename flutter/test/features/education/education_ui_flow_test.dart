import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vitafolio/features/education/presentation/pages/add_education_page.dart';
import 'package:vitafolio/features/education/presentation/pages/education_list_page.dart';
import 'package:vitafolio/features/education/presentation/viewmodels/education_viewmodel.dart';
import 'package:vitafolio/features/personal_details/presentation/widgets/hybrid_search_dropdown.dart';

void main() {
  Widget buildTestWidget(Widget child) {
    return ProviderScope(
      child: MaterialApp(
        home: child,
      ),
    );
  }

  group('Education UI Flow Widget Tests', () {
    testWidgets('EducationListPage renders title and empty state or cards', (tester) async {
      await tester.pumpWidget(buildTestWidget(const EducationListPage()));
      await tester.pumpAndSettle();

      expect(find.text('Education'), findsWidgets);
      expect(find.byType(EducationListPage), findsOneWidget);
    });

    testWidgets('AddEducationPage renders form fields when adding new education', (tester) async {
      await tester.pumpWidget(buildTestWidget(const AddEducationPage(isEditing: false)));
      await tester.pumpAndSettle();

      expect(find.text('Add Education'), findsOneWidget);
      expect(find.text('Add Qualification'), findsOneWidget);
      expect(find.text('Degree *'), findsOneWidget);
      expect(find.text('Field of Study *'), findsOneWidget);
      expect(find.text('Institution Name *'), findsOneWidget);
      expect(find.byType(AddEducationPage), findsOneWidget);
    });

    testWidgets('AddEducationPage required field validation displays error snackbar when empty', (tester) async {
      await tester.pumpWidget(buildTestWidget(const AddEducationPage(isEditing: false)));
      await tester.pumpAndSettle();

      final saveButton = find.text('Save');
      expect(saveButton, findsOneWidget);

      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.text('Please complete required fields (Degree, Field of Study, Institution)'), findsOneWidget);
    });

    testWidgets('AddEducationPage uses HybridSearchDropdown for Degree, Field of Study, Institution Name and opens calendar on date tap', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestWidget(const AddEducationPage(isEditing: false)));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(HybridSearchDropdown, 'Degree *'), findsOneWidget);
      expect(find.widgetWithText(HybridSearchDropdown, 'Field of Study *'), findsOneWidget);
      expect(find.widgetWithText(HybridSearchDropdown, 'Institution Name *'), findsOneWidget);
      expect(find.widgetWithText(HybridSearchDropdown, 'Country'), findsOneWidget);
      expect(find.widgetWithText(HybridSearchDropdown, 'State / Region'), findsOneWidget);
      expect(find.widgetWithText(HybridSearchDropdown, 'City'), findsOneWidget);

      await tester.ensureVisible(find.text('Start Year *'));
      await tester.tap(find.text('Start Year *'));
      await tester.pumpAndSettle();

      expect(find.byType(DatePickerDialog), findsOneWidget);
    });

    test('MockEducationItem preserves location in domain mapping', () {
      const item = MockEducationItem(
        id: 'edu-1',
        degree: 'Bachelor of Technology (B.Tech)',
        fieldOfStudy: 'Computer Science',
        institution: 'IIT Delhi',
        location: 'New Delhi, Delhi, India',
        dateRange: '2020 - 2024',
        grade: '8.8 CGPA',
        description: '',
      );

      final domain = item.toDomain();
      expect(domain.location, 'New Delhi, Delhi, India');

      final roundTrip = MockEducationItem.fromDomain(domain);
      expect(roundTrip.location, 'New Delhi, Delhi, India');
    });
  });
}

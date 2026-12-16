import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vitafolio/features/personal_details/presentation/widgets/hybrid_search_dropdown.dart';
import 'package:vitafolio/features/personal_details/presentation/widgets/personal_details_form.dart';

void main() {
  testWidgets('PersonalDetailsForm requires Email Address and shows Country & City dropdowns', (
    tester,
  ) async {
    final formKey = GlobalKey<FormState>();
    final fullNameController = TextEditingController(text: 'John Doe');
    final jobRoleController = TextEditingController();
    final phoneController = TextEditingController(text: '9876543210');
    final emailController = TextEditingController();
    final linkedinController = TextEditingController();
    final githubController = TextEditingController();
    final websiteController = TextEditingController();

    addTearDown(() {
      fullNameController.dispose();
      jobRoleController.dispose();
      phoneController.dispose();
      emailController.dispose();
      linkedinController.dispose();
      githubController.dispose();
      websiteController.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: PersonalDetailsForm(
              formKey: formKey,
              fullNameController: fullNameController,
              jobRoleController: jobRoleController,
              phoneController: phoneController,
              emailController: emailController,
              linkedinController: linkedinController,
              githubController: githubController,
              websiteController: websiteController,
              selectedCountry: null,
              selectedState: null,
              selectedCity: null,
              onCountryChanged: (_) {},
              onStateChanged: (_) {},
              onCityChanged: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Email Address *'), findsOneWidget);
    expect(find.widgetWithText(HybridSearchDropdown, 'Country'), findsOneWidget);
    expect(find.widgetWithText(HybridSearchDropdown, 'City'), findsOneWidget);

    // Empty email fails validation
    expect(formKey.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Email address is required'), findsOneWidget);

    // Valid email passes validation
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email Address *'),
      'john@example.com',
    );
    expect(formKey.currentState!.validate(), isTrue);
  });
}


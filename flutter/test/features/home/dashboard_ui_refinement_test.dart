import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vitafolio/app/router.dart';
import 'package:vitafolio/core/templates/widgets/template_preview_image.dart';
import 'package:vitafolio/core/theme/theme_provider.dart';
import 'package:vitafolio/core/widgets/app_logo.dart';
import 'package:vitafolio/features/auth/presentation/pages/account_page.dart';
import 'package:vitafolio/features/auth/presentation/pages/login_page.dart';
import 'package:vitafolio/features/auth/presentation/providers/auth_providers.dart';
import 'package:vitafolio/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:vitafolio/features/auth/presentation/widgets/login_popup_dialog.dart';
import 'package:vitafolio/features/home/view/all_resumes_screen.dart';
import 'package:vitafolio/shared/widgets/buttons/primary_button.dart';
import 'package:vitafolio/shared/widgets/cards/resume_card.dart';
import 'package:vitafolio/shared/widgets/inputs/search_field.dart';
import 'package:vitafolio/features/home/view/home_screen.dart';
import 'package:vitafolio/features/home/widgets/greeting_section.dart';
import 'package:vitafolio/features/home/widgets/horizontal_template_selector.dart';
import 'package:vitafolio/features/template_selection/presentation/widgets/template_preview_dialog.dart';
import 'package:vitafolio/features/resume/domain/entities/personal_details.dart';
import 'package:vitafolio/features/resume/domain/entities/resume.dart';
import 'package:vitafolio/features/resume/domain/repositories/resume_repository.dart';
import 'package:vitafolio/features/resume/domain/value_objects/resume_id.dart';
import 'package:vitafolio/features/resume/domain/value_objects/template_id.dart';
import 'package:vitafolio/features/resume/presentation/providers/resume_domain_providers.dart';

import '../auth/auth_viewmodel_test.dart';

class _EmptyResumeRepository implements ResumeRepository {
  _EmptyResumeRepository([this.items = const []]);

  final List<Resume> items;

  @override
  Future<List<Resume>> getAllResumes() async => items;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

GoRouter _createTestRouter({String initialLocation = AppRoutes.home}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.allResumes,
        builder: (context, state) => const AllResumesScreen(),
      ),
      GoRoute(
        path: AppRoutes.account,
        builder: (context, state) => const AccountPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
    ],
  );
}

void main() {
  testWidgets('Dashboard removes Vitafolio logo and header theme button', (
    tester,
  ) async {
    final fakeAuthRepo = FakeAuthRepository()
      ..restoredUser = FakeAuthRepository.sampleUser;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeAuthRepo),
          cleanResumeRepositoryProvider.overrideWithValue(
            _EmptyResumeRepository(),
          ),
        ],
        child: MaterialApp.router(routerConfig: _createTestRouter()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GreetingSection), findsOneWidget);
    expect(find.text('Vitafolio'), findsOneWidget);
    expect(find.byType(AppLogo), findsNothing);
    expect(find.byIcon(Icons.dark_mode_outlined), findsNothing);
    expect(find.byIcon(Icons.light_mode_outlined), findsNothing);
    expect(find.byIcon(Icons.account_circle), findsOneWidget);
    expect(find.byType(LoginPopupDialog), findsNothing);
  });

  testWidgets('HomeScreen shows dismissible login popup once when unauthenticated', (
    tester,
  ) async {
    final fakeAuthRepo = FakeAuthRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeAuthRepo),
          cleanResumeRepositoryProvider.overrideWithValue(
            _EmptyResumeRepository(),
          ),
        ],
        child: MaterialApp.router(routerConfig: _createTestRouter()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginPopupDialog), findsOneWidget);
    expect(find.text('Welcome to Vitafolio'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue without account'), findsOneWidget);

    await tester.ensureVisible(find.text('Continue without account'));
    await tester.tap(find.text('Continue without account'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginPopupDialog), findsNothing);

    // Triggering another rebuild must not reopen the startup popup.
    await tester.pump();
    expect(find.byType(LoginPopupDialog), findsNothing);
  });

  testWidgets('LoginPopupDialog authenticates and dismisses on sign in', (
    tester,
  ) async {
    final fakeAuthRepo = FakeAuthRepository();
    late ProviderContainer container;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeAuthRepo),
          cleanResumeRepositoryProvider.overrideWithValue(
            _EmptyResumeRepository(),
          ),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            container = ProviderScope.containerOf(context);
            return MaterialApp.router(routerConfig: _createTestRouter());
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginPopupDialog), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'vikash@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'Password123',
    );
    await tester.ensureVisible(find.widgetWithText(PrimaryButton, 'Sign In'));
    await tester.tap(find.widgetWithText(PrimaryButton, 'Sign In'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginPopupDialog), findsNothing);
    expect(container.read(authViewModelProvider).isAuthenticated, isTrue);
  });

  testWidgets('Tapping profile icon opens AccountPage with theme toggle', (
    tester,
  ) async {
    final fakeAuthRepo = FakeAuthRepository();
    late ProviderContainer container;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeAuthRepo),
          cleanResumeRepositoryProvider.overrideWithValue(
            _EmptyResumeRepository(),
          ),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            container = ProviderScope.containerOf(context);
            return MaterialApp.router(routerConfig: _createTestRouter());
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Dismiss startup login popup first.
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // Open AccountPage via profile icon even while signed out.
    await tester.tap(find.byIcon(Icons.account_circle_outlined));
    await tester.pumpAndSettle();

    expect(find.byType(AccountPage), findsOneWidget);
    expect(find.text('Dark Mode'), findsOneWidget);

    expect(container.read(themeModeProvider), ThemeMode.system);
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    expect(container.read(themeModeProvider), ThemeMode.dark);
  });

  testWidgets('Signed-in AccountPage includes Dark Mode toggle', (
    tester,
  ) async {
    final fakeAuthRepo = FakeAuthRepository()
      ..restoredUser = FakeAuthRepository.sampleUser;
    late ProviderContainer container;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeAuthRepo),
          cleanResumeRepositoryProvider.overrideWithValue(
            _EmptyResumeRepository(),
          ),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            container = ProviderScope.containerOf(context);
            return MaterialApp.router(routerConfig: _createTestRouter());
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.account_circle));
    await tester.pumpAndSettle();

    expect(find.byType(AccountPage), findsOneWidget);
    expect(find.text('Vikash'), findsOneWidget);
    expect(find.text('Dark Mode'), findsOneWidget);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    expect(container.read(themeModeProvider), ThemeMode.dark);
  });

  testWidgets('HomeScreen displays template previews and opens TemplatePreviewDialog', (
    tester,
  ) async {
    final fakeAuthRepo = FakeAuthRepository()
      ..restoredUser = FakeAuthRepository.sampleUser;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeAuthRepo),
          cleanResumeRepositoryProvider.overrideWithValue(
            _EmptyResumeRepository(),
          ),
        ],
        child: MaterialApp.router(routerConfig: _createTestRouter()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HorizontalTemplateSelector), findsOneWidget);
    expect(find.text('Choose Template'), findsOneWidget);
    expect(find.byType(GridView), findsOneWidget);
    expect(find.byIcon(Icons.visibility_outlined), findsWidgets);

    await tester.ensureVisible(find.byIcon(Icons.visibility_outlined).first);
    await tester.tap(find.byIcon(Icons.visibility_outlined).first);
    await tester.pumpAndSettle();

    expect(find.byType(TemplatePreviewDialog), findsOneWidget);
    expect(find.text('Use This Template'), findsOneWidget);
  });

  testWidgets('Resume cards show thumbnails and View All opens AllResumesScreen with search bar', (
    tester,
  ) async {
    final fakeAuthRepo = FakeAuthRepository()
      ..restoredUser = FakeAuthRepository.sampleUser;

    final sampleResumes = [
      Resume(
        id: const ResumeId('res-1'),
        title: 'Flutter Lead Resume',
        selectedTemplateId: const TemplateId('modern'),
        personalDetails: const PersonalDetails(
          fullName: 'Vikash',
          jobTitle: 'Senior Flutter Engineer',
          email: 'vikash@example.com',
          phoneNumber: '9876543210',
          address: 'Bengaluru, Karnataka, India',
        ),
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 18),
      ),
      Resume(
        id: const ResumeId('res-2'),
        title: 'Backend Architect CV',
        selectedTemplateId: const TemplateId('ats'),
        personalDetails: const PersonalDetails(
          fullName: 'Vikash',
          jobTitle: 'Node.js Architect',
          email: 'vikash@example.com',
          phoneNumber: '9876543210',
          address: 'Delhi, Delhi, India',
        ),
        createdAt: DateTime(2026, 12, 2),
        updatedAt: DateTime(2026, 12, 19),
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeAuthRepo),
          cleanResumeRepositoryProvider.overrideWithValue(
            _EmptyResumeRepository(sampleResumes),
          ),
        ],
        child: MaterialApp.router(routerConfig: _createTestRouter()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ResumeCard), findsNWidgets(2));
    expect(find.byType(TemplatePreviewImage), findsWidgets);

    // Recent Resumes section has View All
    await tester.tap(find.text('View All').first);
    await tester.pumpAndSettle();

    expect(find.byType(AllResumesScreen), findsOneWidget);
    expect(find.text('All Resumes'), findsOneWidget);
    expect(find.byType(SearchField), findsOneWidget);
    expect(find.text('Flutter Lead Resume'), findsOneWidget);
    expect(find.text('Backend Architect CV'), findsOneWidget);

    // Search filters resumes on AllResumesScreen
    await tester.enterText(find.byType(SearchField), 'Architect');
    await tester.pumpAndSettle();

    expect(find.text('Flutter Lead Resume'), findsNothing);
    expect(find.text('Backend Architect CV'), findsOneWidget);
  });
}

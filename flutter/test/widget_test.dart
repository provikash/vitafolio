import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vitafolio/app/app.dart';
import 'package:vitafolio/data/models/resume_model.dart';
import 'package:vitafolio/data/repositories/resume_repository.dart';
import 'package:vitafolio/data/repositories/repository_provider.dart';

import 'package:vitafolio/features/auth/presentation/providers/auth_providers.dart';
import 'package:vitafolio/features/resume/domain/repositories/resume_repository.dart' as domain;
import 'package:vitafolio/features/resume/presentation/providers/resume_domain_providers.dart';

import 'features/auth/auth_viewmodel_test.dart';

class FakeDomainResumeRepository implements domain.ResumeRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeResumeRepository implements ResumeRepository {
  @override
  Future<ResumeModel> createResume(ResumeModel resume) async => resume;
  @override
  Future<ResumeModel?> getResume(int id) async => null;
  @override
  Future<List<ResumeModel>> getAllResumes() async => [];
  @override
  Future<void> updateResume(ResumeModel resume) async {}
  @override
  Future<void> deleteResume(int id) async {}
  @override
  Future<ResumeModel> duplicateResume(int id, String defaultSuffix) async =>
      ResumeModel();
  @override
  Future<void> renameResume(int id, String newName) async {}
  @override
  Future<List<ResumeModel>> searchResumes(String query) async => [];
  @override
  Future<List<ResumeModel>> sortResumes(
    List<ResumeModel> resumes,
    String sortBy,
  ) async => resumes;
  @override
  Future<Map<String, int>> getResumeStatistics() async => {};
  @override
  Future<bool> checkResumeExists(int id) async => false;
  @override
  Future<void> updateSelectedTemplate(int id, String templateId) async {}
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          resumeRepositoryProvider.overrideWithValue(FakeResumeRepository()),
          cleanResumeRepositoryProvider.overrideWithValue(FakeDomainResumeRepository()),
        ],
        child: const App(),
      ),
    );

    expect(find.byType(MaterialApp), findsOneWidget);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
  });
}

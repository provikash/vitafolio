import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';
import 'package:path/path.dart' as p;
import 'package:vitafolio/core/database/database_constants.dart';
import 'package:vitafolio/features/resume/data/datasources/resume_local_datasource.dart';
import 'package:vitafolio/features/resume/data/models/resume_model.dart';
import 'package:vitafolio/features/resume/data/repositories/resume_repository_impl.dart';
import 'package:vitafolio/features/resume/domain/entities/certification.dart';
import 'package:vitafolio/features/resume/domain/entities/education.dart';
import 'package:vitafolio/features/resume/domain/entities/experience.dart';
import 'package:vitafolio/features/resume/domain/entities/language.dart';
import 'package:vitafolio/features/resume/domain/entities/personal_details.dart';
import 'package:vitafolio/features/resume/domain/entities/professional_summary.dart';
import 'package:vitafolio/features/resume/domain/entities/project.dart';
import 'package:vitafolio/features/resume/domain/entities/resume.dart';
import 'package:vitafolio/features/resume/domain/entities/skill.dart';
import 'package:vitafolio/features/resume/domain/services/resume_parser.dart';
import 'package:vitafolio/features/resume/domain/services/resume_pdf_generator.dart';
import 'package:vitafolio/features/resume/domain/value_objects/resume_id.dart';
import 'package:vitafolio/features/resume/domain/value_objects/template_id.dart';

class _NoopParser implements ResumeParser {
  @override
  Future<Resume> parseFile(String filePath) => throw UnimplementedError();

  @override
  Future<Resume> parseText(String rawText) => throw UnimplementedError();
}

class _NoopPdfGenerator implements ResumePdfGenerator {
  @override
  Future<List<int>> generatePdf(Resume resume) => throw UnimplementedError();

  @override
  Future<List<int>> generatePreview(Resume resume) => throw UnimplementedError();
}

Future<void> _initNativeIsarCore() async {
  final packageConfigFile = File(p.join(Directory.current.path, '.dart_tool', 'package_config.json'));
  if (!await packageConfigFile.exists()) {
    throw StateError('Unable to locate .dart_tool/package_config.json');
  }
  final decoded = jsonDecode(await packageConfigFile.readAsString()) as Map<String, dynamic>;
  final packages = (decoded['packages'] as List<dynamic>).cast<Map<String, dynamic>>();
  final isarLibsEntry = packages.firstWhere(
    (pkg) => pkg['name'] == 'isar_flutter_libs',
    orElse: () => throw StateError('isar_flutter_libs not found in package_config.json'),
  );
  final rawRootUri = isarLibsEntry['rootUri'] as String;
  final pkgRoot = rawRootUri.startsWith('file://')
      ? Uri.parse(rawRootUri).toFilePath()
      : p.normalize(p.join(packageConfigFile.parent.path, rawRootUri));

  if (Platform.isLinux) {
    await Isar.initializeIsarCore(
      libraries: {Abi.linuxX64: p.join(pkgRoot, 'linux', 'libisar.so')},
    );
  } else if (Platform.isMacOS) {
    await Isar.initializeIsarCore(
      libraries: {
        Abi.macosArm64: p.join(pkgRoot, 'macos', 'libisar.dylib'),
        Abi.macosX64: p.join(pkgRoot, 'macos', 'libisar.dylib'),
      },
    );
  } else if (Platform.isWindows) {
    await Isar.initializeIsarCore(
      libraries: {Abi.windowsX64: p.join(pkgRoot, 'windows', 'isar.dll')},
    );
  }
}

void main() {
  late Directory tempDir;
  late Isar isar;
  late ResumeRepositoryImpl repository;

  setUpAll(() async {
    await _initNativeIsarCore();
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('vitafolio_resume_crud_');
    isar = await Isar.open(
      DatabaseConstants.collections,
      directory: tempDir.path,
      name: 'vitafolio_test_${DateTime.now().microsecondsSinceEpoch}',
    );
    repository = ResumeRepositoryImpl(
      localDataSource: ResumeLocalDataSourceImpl(isar),
      parser: _NoopParser(),
      pdfGenerator: _NoopPdfGenerator(),
    );
  });

  tearDown(() async {
    if (isar.isOpen) {
      await isar.close(deleteFromDisk: true);
    }
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('create, save, load, update, duplicate, and delete resume with all sections', () async {
    final now = DateTime.utc(2026, 12, 8, 10, 0);
    final input = Resume(
      id: const ResumeId(''),
      title: 'Senior Flutter Engineer',
      isTitleManuallySet: true,
      selectedTemplateId: const TemplateId('modern_clean'),
      fontFamily: 'inter',
      createdAt: now,
      updatedAt: now,
      personalDetails: const PersonalDetails(
        fullName: 'Vikash Sharma',
        email: 'vikash@example.com',
        phoneNumber: '+91 9876543210',
        address: 'Bengaluru, India',
        jobTitle: 'Staff Engineer',
      ),
      summary: const ProfessionalSummary(
        summaryText: 'Experienced mobile and full-stack architect.',
      ),
      experiences: const [
        Experience(
          id: 'exp-1',
          jobTitle: 'Lead Engineer',
          company: 'Acme Corp',
          location: 'Remote',
          startDate: 'Jan 2022',
          isCurrentRole: true,
          description: 'Built Flutter apps.',
        ),
      ],
      projects: [
        Project(
          id: 'proj-1',
          name: 'Vitafolio',
          role: 'Creator',
          description: 'Resume builder app',
          technologies: const ['Flutter', 'Isar'],
          startDate: DateTime.utc(2025, 1, 1),
          isOngoing: true,
        ),
      ],
      educations: const [
        Education(
          id: 'edu-1',
          degree: 'B.Tech',
          fieldOfStudy: 'Computer Science',
          institution: 'IIT',
          location: 'India',
          startYear: '2016',
          endYear: '2020',
        ),
      ],
      skills: const [Skill(id: 'sk-1', name: 'Dart', level: 'Expert')],
      certifications: const [
        Certification(
          id: 'cert-1',
          name: 'AWS Solutions Architect',
          organization: 'AWS',
          issueDate: '2024',
        ),
      ],
      languages: const [
        Language(id: 'lang-1', name: 'English', proficiencyLevel: 'Fluent'),
      ],
    );

    // Create & Save
    final created = await repository.createResume(input);
    expect(created.id.value, isNotEmpty);
    expect(created.title, 'Senior Flutter Engineer');

    // Load single & list
    final loaded = await repository.getResume(created.id);
    expect(loaded, isNotNull);
    expect(loaded!.personalDetails?.fullName, 'Vikash Sharma');
    expect(loaded.experiences.length, 1);
    expect(loaded.projects.length, 1);
    expect(loaded.projects.first.technologies, ['Flutter', 'Isar']);
    expect(loaded.educations.length, 1);
    expect(loaded.skills.length, 1);
    expect(loaded.certifications.length, 1);
    expect(loaded.languages.length, 1);

    final all = await repository.getAllResumes();
    expect(all.length, 1);

    // Update
    final updatedInput = loaded.copyWith(
      title: 'Principal Engineer',
      selectedTemplateId: const TemplateId('ats_pro'),
      fontFamily: 'roboto',
      updatedAt: now.add(const Duration(hours: 1)),
    );
    final updated = await repository.updateResume(updatedInput);
    expect(updated.title, 'Principal Engineer');

    final reloadedAfterUpdate = await repository.getResume(created.id);
    expect(reloadedAfterUpdate?.title, 'Principal Engineer');
    expect(reloadedAfterUpdate?.selectedTemplateId.value, 'ats_pro');
    expect(reloadedAfterUpdate?.fontFamily, 'roboto');

    // Duplicate
    final duplicated = await repository.duplicateResume(created.id);
    expect(duplicated.id.value, isNot(created.id.value));
    expect((await repository.getAllResumes()).length, 2);

    // Delete
    await repository.deleteResume(created.id);
    expect(await repository.getResume(created.id), isNull);
    expect((await repository.getAllResumes()).length, 1);
  });

  test('loads legacy/current-version ResumeDbModel records across DB reopen', () async {
    final dbName = 'compat_test_${DateTime.now().microsecondsSinceEpoch}';
    final legacyRecord = ResumeDbModel()
      ..title = 'Existing Saved Resume'
      ..selectedTemplateId = 'classic_standard'
      ..createdAt = DateTime.utc(2026, 7, 1)
      ..updatedAt = DateTime.utc(2026, 7, 2)
      ..personalDetails = (PersonalDetailsModel()
        ..fullName = 'Existing User'
        ..email = 'existing@example.com');
    // Intentionally leave nullable current-version fields unset:
    // isTitleManuallySet, fontFamily, domainId, projects, experiences, etc.

    final firstOpen = await Isar.open(
      DatabaseConstants.collections,
      directory: tempDir.path,
      name: dbName,
    );
    late int savedId;
    await firstOpen.writeTxn(() async {
      savedId = await firstOpen.collection<ResumeDbModel>().put(legacyRecord);
    });
    await firstOpen.close();

    // Reopen from disk and load via ResumeRepositoryImpl
    final reopened = await Isar.open(
      DatabaseConstants.collections,
      directory: tempDir.path,
      name: dbName,
    );
    try {
      final reopenedRepo = ResumeRepositoryImpl(
        localDataSource: ResumeLocalDataSourceImpl(reopened),
        parser: _NoopParser(),
        pdfGenerator: _NoopPdfGenerator(),
      );

      final loaded = await reopenedRepo.getResume(ResumeId(savedId.toString()));
      expect(loaded, isNotNull);
      expect(loaded!.title, 'Existing Saved Resume');
      expect(loaded.isTitleManuallySet, isFalse);
      expect(loaded.fontFamily, 'roboto');
      expect(loaded.selectedTemplateId.value, 'classic_standard');
      expect(loaded.personalDetails?.fullName, 'Existing User');
      expect(loaded.projects, isEmpty);
      expect(loaded.experiences, isEmpty);
    } finally {
      await reopened.close(deleteFromDisk: true);
    }
  });
}

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:vitafolio/core/database/database_constants.dart';
import 'package:vitafolio/core/database/isar_service.dart';

void main() {
  tearDown(() {
    IsarService.instance.resetForTesting();
  });

  test('Isar database constants check', () {
    expect(DatabaseConstants.databaseName, equals('vitafolio'));
    expect(DatabaseConstants.collections.isNotEmpty, isTrue);
  });

  test('IsarService singleton instance check', () {
    final service = IsarService.instance;
    expect(service, isNotNull);
    expect(service.isInitialized, isFalse);
  });

  test('IsarService.initialize backs up existing files and never deletes data on failure', () async {
    final tempRoot = await Directory.systemTemp.createTemp('vitafolio_isar_test_');
    addTearDown(() async {
      if (await tempRoot.exists()) {
        await tempRoot.delete(recursive: true);
      }
    });

    final dbDir = Directory(p.join(tempRoot.path, 'databases'));
    await dbDir.create(recursive: true);
    final originalFile = File(p.join(dbDir.path, 'default.isar'));
    await originalFile.writeAsString('important-user-resume-bytes');

    await expectLater(
      IsarService.instance.initialize(
        directoryProvider: () async => dbDir,
        opener: (_) async => throw StateError('Simulated Isar open failure'),
      ),
      throwsA(isA<DatabaseInitializationException>()),
    );

    // Original file must NEVER be deleted.
    expect(await originalFile.exists(), isTrue);
    expect(await originalFile.readAsString(), 'important-user-resume-bytes');

    // A non-destructive backup directory must have been created.
    final lastError = IsarService.instance.lastError;
    expect(lastError, isNotNull);
    expect(lastError!.backupPath, isNotNull);

    final backupFile = File(p.join(lastError.backupPath!, 'default.isar'));
    expect(await backupFile.exists(), isTrue);
    expect(await backupFile.readAsString(), 'important-user-resume-bytes');
    expect(IsarService.instance.isInitialized, isFalse);
  });
}

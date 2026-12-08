import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:isar/isar.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:vitafolio/core/database/database_constants.dart';
import 'package:vitafolio/core/database/database_logger.dart';
import 'package:vitafolio/core/security/exception_handler.dart';
import 'package:vitafolio/data/models/resume_model.dart';

/// Recoverable exception thrown when Isar fails to open without losing data.
class DatabaseInitializationException implements Exception {
  const DatabaseInitializationException({
    required this.message,
    required this.cause,
    this.backupPath,
  });

  final String message;
  final Object cause;
  final String? backupPath;

  @override
  String toString() {
    if (backupPath != null) {
      return '$message (Backup saved at: $backupPath)';
    }
    return message;
  }
}

/// Singleton database service for managing the Isar database lifecycle.
class IsarService {
  Isar? _isar;
  bool _initialized = false;
  DatabaseInitializationException? _lastError;
  String? _lastBackupPath;

  IsarService._internal();

  static final IsarService instance = IsarService._internal();

  bool get isInitialized => _initialized && _isar != null;
  DatabaseInitializationException? get lastError => _lastError;
  String? get lastBackupPath => _lastBackupPath;

  Isar get isar {
    final currentDb = _isar;
    if (currentDb == null) {
      throw StateError(
        'Isar database has not been initialized. Call initialize() first.',
      );
    }
    return currentDb;
  }

  @visibleForTesting
  set isar(Isar value) {
    _isar = value;
    _initialized = true;
    _lastError = null;
  }

  @visibleForTesting
  void resetForTesting() {
    _isar = null;
    _initialized = false;
    _lastError = null;
    _lastBackupPath = null;
  }

  Future<void> initialize({
    Future<Directory> Function()? directoryProvider,
    Future<Isar> Function(String directoryPath)? opener,
  }) async {
    if (_initialized) return;

    Directory? databaseDir;
    try {
      databaseDir = directoryProvider != null
          ? await directoryProvider()
          : Directory(
              p.join(
                (await getApplicationDocumentsDirectory()).path,
                'databases',
              ),
            );

      if (!await databaseDir.exists()) {
        await databaseDir.create(recursive: true);
      }

      _isar = opener != null
          ? await opener(databaseDir.path)
          : await Isar.open(
              DatabaseConstants.collections,
              directory: databaseDir.path,
            );
      _initialized = true;
      _lastError = null;
      DatabaseLogger.info('Isar database initialized successfully.');
    } catch (e, stackTrace) {
      DatabaseLogger.error(
        'Failed to initialize Isar database. Preserving existing files.',
        err: e,
        st: stackTrace,
      );

      final backupPath = await _backupDatabaseDirectory(databaseDir);
      _lastBackupPath = backupPath;
      final recoverableError = DatabaseInitializationException(
        message: backupPath != null
            ? 'Could not open your resume database. Your existing data was preserved and backed up.'
            : 'Could not open your resume database. Please retry.',
        cause: e,
        backupPath: backupPath,
      );
      _lastError = recoverableError;
      throw recoverableError;
    }
  }

  Future<String?> _backupDatabaseDirectory(Directory? sourceDir) async {
    if (sourceDir == null || !await sourceDir.exists()) {
      return null;
    }

    try {
      final entries = await sourceDir.list(recursive: false).toList();
      if (entries.isEmpty) {
        return null;
      }

      final timestamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .replaceAll('.', '-');
      final backupDir = Directory(
        p.join(sourceDir.parent.path, 'databases_backup_$timestamp'),
      );
      await backupDir.create(recursive: true);

      for (final entity in entries) {
        if (entity is File) {
          final targetFile = File(p.join(backupDir.path, p.basename(entity.path)));
          await entity.copy(targetFile.path);
        }
      }

      DatabaseLogger.info(
        'Created non-destructive Isar database backup at ${backupDir.path}',
      );
      return backupDir.path;
    } catch (backupError, backupStack) {
      DatabaseLogger.error(
        'Failed to create database backup copy',
        err: backupError,
        st: backupStack,
      );
      return null;
    }
  }

  Future<void> close() async {
    await _isar?.close();
    _isar = null;
    _initialized = false;
  }

  // --- CRUD Queries ---

  Future<void> saveResume(ResumeModel resume) async {
    await ExceptionHandler.runAsyncSafely(() async {
      final db = isar;
      await db.writeTxn(() async {
        final id = await db.resumeModels.put(resume);
        DatabaseLogger.info('Saved resume with ID $id into Isar');
      });
    }, context: 'IsarService.saveResume');
  }

  Future<ResumeModel?> getResume(int id) async {
    return await ExceptionHandler.runAsyncSafely<ResumeModel?>(() async {
      return isar.resumeModels.get(id);
    }, context: 'IsarService.getResume');
  }

  Future<List<ResumeModel>> getAllResumes() async {
    return await ExceptionHandler.runAsyncSafely(
          () async {
            return isar.resumeModels.where().sortByLastUpdatedDesc().findAll();
          },
          context: 'IsarService.getAllResumes',
          fallback: <ResumeModel>[],
        ) ??
        <ResumeModel>[];
  }

  Future<void> deleteResume(int id) async {
    await ExceptionHandler.runAsyncSafely(() async {
      final db = isar;
      await db.writeTxn(() async {
        final deleted = await db.resumeModels.delete(id);
        DatabaseLogger.info('Deleted resume ID $id: $deleted');
      });
    }, context: 'IsarService.deleteResume');
  }

  Future<List<ResumeModel>> searchResumes(String query) async {
    return await ExceptionHandler.runAsyncSafely(
          () async {
            if (query.isEmpty) {
              return getAllResumes();
            }
            final lowerQuery = query.toLowerCase();

            return isar.resumeModels
                .filter()
                .resumeNameContains(lowerQuery, caseSensitive: false)
                .sortByLastUpdatedDesc()
                .findAll();
          },
          context: 'IsarService.searchResumes',
          fallback: <ResumeModel>[],
        ) ??
        <ResumeModel>[];
  }
}

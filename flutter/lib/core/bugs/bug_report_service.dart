import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:vitafolio/core/config/api_config.dart';

/// Captures application bugs/exceptions automatically and via user reports,
/// queueing them offline when unreachable and syncing to the Super Admin panel.
class BugReportService {
  BugReportService._();

  static final BugReportService instance = BugReportService._();

  static const String _queueFileName = 'pending_bug_reports.json';
  bool _isReporting = false;
  bool _initialized = false;

  Dio? _dio;

  Dio get _client =>
      _dio ??= Dio(
        BaseOptions(
          baseUrl: ApiConfig.baseUrl,
          connectTimeout: const Duration(seconds: 6),
          receiveTimeout: const Duration(seconds: 10),
          headers: const {'Content-Type': 'application/json'},
        ),
      );

  /// Installs global Flutter framework and platform error hooks.
  void installGlobalHandlers() {
    if (_initialized) return;
    _initialized = true;

    final previousFlutterError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      previousFlutterError?.call(details);
      unawaited(
        reportError(
          details.exception,
          stackTrace: details.stack,
          context: details.context?.toDescription() ?? 'FlutterError',
          severity: 'high',
          source: 'auto',
        ),
      );
    };

    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      unawaited(
        reportError(
          error,
          stackTrace: stack,
          context: 'PlatformDispatcher',
          severity: 'critical',
          source: 'auto',
        ),
      );
      return false;
    };

    unawaited(flushPendingReports());
  }

  /// Reports an error or manual user bug report to the backend, queueing offline if needed.
  Future<bool> reportError(
    Object error, {
    StackTrace? stackTrace,
    String? context,
    String severity = 'medium',
    String source = 'auto',
    String? title,
    String? userEmail,
  }) async {
    if (_isReporting) return false;
    _isReporting = true;

    try {
      final message = error.toString();
      final computedTitle =
          (title != null && title.trim().isNotEmpty)
              ? title.trim()
              : _deriveTitle(message, context);

      final payload = <String, dynamic>{
        'title': computedTitle,
        'message': message.length > 4800 ? message.substring(0, 4800) : message,
        if (stackTrace != null)
          'stackTrace': stackTrace.toString().length > 14000
              ? stackTrace.toString().substring(0, 14000)
              : stackTrace.toString(),
        if (context != null && context.isNotEmpty) 'context': context,
        'severity': severity,
        'source': source,
        'appVersion': '1.0.0+1',
        'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
        if (userEmail != null && userEmail.isNotEmpty) 'userEmail': userEmail,
      };

      final sent = await _sendPayload(payload);
      if (!sent) {
        await _enqueueOffline(payload);
      }
      return sent;
    } finally {
      _isReporting = false;
    }
  }

  /// Flushes any queued offline bug reports when connectivity returns.
  Future<void> flushPendingReports() async {
    try {
      final file = await _getQueueFile();
      if (!await file.exists()) return;

      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! List || decoded.isEmpty) return;

      final remaining = <Map<String, dynamic>>[];
      for (final item in decoded.whereType<Map<String, dynamic>>()) {
        final sent = await _sendPayload(item);
        if (!sent) {
          remaining.add(item);
        }
      }

      if (remaining.isEmpty) {
        await file.delete();
      } else {
        await file.writeAsString(jsonEncode(remaining), flush: true);
      }
    } catch (_) {
      // Ignore queue flush errors silently
    }
  }

  Future<bool> _sendPayload(Map<String, dynamic> payload) async {
    try {
      final res = await _client.post<dynamic>('/api/v1/bugs', data: payload);
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  Future<void> _enqueueOffline(Map<String, dynamic> payload) async {
    try {
      final file = await _getQueueFile();
      List<dynamic> list = [];
      if (await file.exists()) {
        final raw = await file.readAsString();
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          list = decoded;
        }
      }
      list.add(payload);
      // Cap offline queue to last 50 reports
      if (list.length > 50) {
        list = list.sublist(list.length - 50);
      }
      await file.writeAsString(jsonEncode(list), flush: true);
    } catch (_) {
      // Avoid throwing from error reporter
    }
  }

  Future<File> _getQueueFile() async {
    final docDir = await getApplicationDocumentsDirectory();
    return File(p.join(docDir.path, _queueFileName));
  }

  String _deriveTitle(String message, String? context) {
    final firstLine = message.split('\n').first.trim();
    final base = firstLine.isEmpty ? 'Application Error' : firstLine;
    final prefixed = context != null && context.isNotEmpty ? '[$context] $base' : base;
    return prefixed.length > 180 ? prefixed.substring(0, 180) : prefixed;
  }
}

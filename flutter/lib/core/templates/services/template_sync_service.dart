import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:vitafolio/core/config/api_config.dart';
import 'package:vitafolio/core/templates/models/resume_template.dart';

/// Syncs super-admin uploaded resume templates from the backend and persists them
/// locally so they remain available offline.
class TemplateSyncService {
  TemplateSyncService._();

  static final TemplateSyncService instance = TemplateSyncService._();

  static const String _cacheDirName = 'cached_templates';
  static const String _manifestFileName = 'manifest.json';

  Future<Directory> _getCacheDir() async {
    final docDir = await getApplicationDocumentsDirectory();
    final cacheDir = Directory(p.join(docDir.path, _cacheDirName));
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }
    return cacheDir;
  }

  /// Loads previously synced templates from local offline storage.
  Future<List<ResumeTemplate>> loadCachedTemplates() async {
    try {
      final cacheDir = await _getCacheDir();
      final manifestFile = File(p.join(cacheDir.path, _manifestFileName));
      if (!await manifestFile.exists()) {
        return const [];
      }

      final raw = await manifestFile.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];

      return decoded
          .whereType<Map<String, dynamic>>()
          .map(_fromManifestJson)
          .where((t) => t != null)
          .cast<ResumeTemplate>()
          .toList();
    } catch (e) {
      debugPrint('[TemplateSyncService] Failed to load cached templates: $e');
      return const [];
    }
  }

  /// Fetches active templates from the backend, downloads preview images locally,
  /// and saves an offline manifest.
  Future<List<ResumeTemplate>?> syncFromBackend({Dio? dio}) async {
    try {
      final client =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: ApiConfig.baseUrl,
              connectTimeout: const Duration(seconds: 6),
              receiveTimeout: const Duration(seconds: 12),
            ),
          );

      final response = await client.get<Map<String, dynamic>>(
        '/api/v1/templates',
      );
      final rawTemplates = response.data?['templates'];
      if (rawTemplates is! List) return null;

      final cacheDir = await _getCacheDir();
      final manifestEntries = <Map<String, dynamic>>[];
      final result = <ResumeTemplate>[];

      for (final item in rawTemplates.whereType<Map<String, dynamic>>()) {
        final slug = item['slug']?.toString() ?? '';
        if (slug.isEmpty) continue;

        final version = (item['version'] as num?)?.toInt() ?? 1;
        final previewUrl = item['previewUrl']?.toString() ?? '';
        final localImagePath = p.join(cacheDir.path, '${slug}_v$version.img');
        final localFile = File(localImagePath);

        if (!await localFile.exists() && previewUrl.isNotEmpty) {
          try {
            final imgRes = await client.get<List<int>>(
              previewUrl,
              options: Options(responseType: ResponseType.bytes),
            );
            final bytes = imgRes.data;
            if (bytes != null && bytes.isNotEmpty) {
              await localFile.writeAsBytes(bytes, flush: true);
            }
          } catch (e) {
            debugPrint(
              '[TemplateSyncService] Preview download failed for $slug: $e',
            );
          }
        }

        final entry = <String, dynamic>{
          ...item,
          'localPreviewPath': localImagePath,
        };
        manifestEntries.add(entry);
        final tpl = _fromManifestJson(entry);
        if (tpl != null) {
          result.add(tpl);
        }
      }

      final manifestFile = File(p.join(cacheDir.path, _manifestFileName));
      await manifestFile.writeAsString(
        jsonEncode(manifestEntries),
        flush: true,
      );

      return result;
    } catch (e) {
      debugPrint('[TemplateSyncService] Offline or sync error: $e');
      return null;
    }
  }

  ResumeTemplate? _fromManifestJson(Map<String, dynamic> json) {
    final slug = json['slug']?.toString() ?? '';
    final name = json['name']?.toString() ?? '';
    if (slug.isEmpty || name.isEmpty) return null;

    final categoryStr = json['category']?.toString() ?? 'professional';
    final colorHex = json['accentColorHex']?.toString() ?? '#1565C0';
    final rawLayout = json['layoutConfig'];
    final layoutConfig = rawLayout is Map<String, dynamic>
        ? TemplateLayoutConfig.fromJson(rawLayout)
        : null;

    return ResumeTemplate(
      id: slug,
      name: name,
      description: json['description']?.toString() ?? '',
      category: TemplateCategoryExtension.fromString(categoryStr),
      thumbnail: 'assets/templates/previews/modern.png',
      previewAsset: 'assets/templates/previews/modern.png',
      atsRating: (json['atsRating'] as num?)?.toInt() ?? 5,
      accentColor: _parseColor(colorHex),
      isDefault: json['isDefault'] == true,
      requiresProfileImage: json['requiresProfileImage'] == true,
      localPreviewPath: json['localPreviewPath']?.toString(),
      baseRenderer: json['baseRenderer']?.toString() ?? 'modern',
      layoutConfig: layoutConfig,
      isRemote: true,
      version: (json['version'] as num?)?.toInt() ?? 1,
    );
  }

  Color _parseColor(String hex) {
    final clean = hex.replaceFirst('#', '');
    if (clean.length == 6) {
      final parsed = int.tryParse('FF$clean', radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return const Color(0xFF1565C0);
  }
}

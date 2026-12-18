import 'package:flutter/material.dart';
import 'package:vitafolio/core/templates/renderers/template_renderer.dart';
import 'package:vitafolio/core/templates/themes/template_theme.dart';

enum TemplateCategory { ats, professional, executive, academic }

extension TemplateCategoryExtension on TemplateCategory {
  String get label {
    switch (this) {
      case TemplateCategory.ats:
        return 'ATS';
      case TemplateCategory.professional:
        return 'Professional';
      case TemplateCategory.executive:
        return 'Executive';
      case TemplateCategory.academic:
        return 'Academic';
    }
  }

  static TemplateCategory fromString(String value) {
    switch (value.toLowerCase()) {
      case 'ats':
        return TemplateCategory.ats;
      case 'executive':
        return TemplateCategory.executive;
      case 'academic':
        return TemplateCategory.academic;
      case 'professional':
      default:
        return TemplateCategory.professional;
    }
  }
}

class ResumeTemplate {
  final String id;
  final String name;
  final String description;
  final TemplateCategory category;
  final String thumbnail;
  final String previewAsset;
  final int atsRating;
  final Color accentColor;
  final bool isDefault;
  final ResumeTemplateRenderer? renderer;
  final ResumeTheme? theme;
  final bool requiresProfileImage;
  final String? localPreviewPath;
  final String? baseRenderer;
  final bool isRemote;
  final int version;

  const ResumeTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.thumbnail,
    required this.previewAsset,
    required this.atsRating,
    required this.accentColor,
    required this.isDefault,
    this.renderer,
    this.theme,
    this.requiresProfileImage = false,
    this.localPreviewPath,
    this.baseRenderer,
    this.isRemote = false,
    this.version = 1,
  });

  ResumeTemplate copyWith({
    String? localPreviewPath,
    String? baseRenderer,
    bool? isRemote,
    int? version,
  }) {
    return ResumeTemplate(
      id: id,
      name: name,
      description: description,
      category: category,
      thumbnail: thumbnail,
      previewAsset: previewAsset,
      atsRating: atsRating,
      accentColor: accentColor,
      isDefault: isDefault,
      renderer: renderer,
      theme: theme,
      requiresProfileImage: requiresProfileImage,
      localPreviewPath: localPreviewPath ?? this.localPreviewPath,
      baseRenderer: baseRenderer ?? this.baseRenderer,
      isRemote: isRemote ?? this.isRemote,
      version: version ?? this.version,
    );
  }
}

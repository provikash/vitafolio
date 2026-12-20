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

/// Structured PDF layout specification uploaded by Super Admin and cached offline.
class TemplateLayoutConfig {
  final String headerStyle;
  final String columnLayout;
  final String fontFamily;
  final double fontSizeScale;
  final List<String> sectionOrder;
  final bool showDividers;
  final bool showProfileImage;
  final String skillStyle;
  final String pageMargin;

  const TemplateLayoutConfig({
    this.headerStyle = 'left_aligned',
    this.columnLayout = 'single_column',
    this.fontFamily = 'inter',
    this.fontSizeScale = 1.0,
    this.sectionOrder = const [
      'summary',
      'experience',
      'education',
      'skills',
      'projects',
      'certifications',
      'languages',
    ],
    this.showDividers = true,
    this.showProfileImage = false,
    this.skillStyle = 'chips',
    this.pageMargin = 'normal',
  });

  factory TemplateLayoutConfig.fromJson(Map<String, dynamic> json) {
    final rawSections = json['sectionOrder'];
    final sections = rawSections is List
        ? rawSections.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : const <String>[
            'summary',
            'experience',
            'education',
            'skills',
            'projects',
            'certifications',
            'languages',
          ];

    return TemplateLayoutConfig(
      headerStyle: json['headerStyle']?.toString() ?? 'left_aligned',
      columnLayout: json['columnLayout']?.toString() ?? 'single_column',
      fontFamily: json['fontFamily']?.toString() ?? 'inter',
      fontSizeScale: ((json['fontSizeScale'] as num?)?.toDouble() ?? 1.0)
          .clamp(0.85, 1.15),
      sectionOrder: sections.isEmpty
          ? const [
              'summary',
              'experience',
              'education',
              'skills',
              'projects',
              'certifications',
              'languages',
            ]
          : sections,
      showDividers: json['showDividers'] != false,
      showProfileImage: json['showProfileImage'] == true,
      skillStyle: json['skillStyle']?.toString() ?? 'chips',
      pageMargin: json['pageMargin']?.toString() ?? 'normal',
    );
  }

  Map<String, dynamic> toJson() => {
        'headerStyle': headerStyle,
        'columnLayout': columnLayout,
        'fontFamily': fontFamily,
        'fontSizeScale': fontSizeScale,
        'sectionOrder': sectionOrder,
        'showDividers': showDividers,
        'showProfileImage': showProfileImage,
        'skillStyle': skillStyle,
        'pageMargin': pageMargin,
      };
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
  final TemplateLayoutConfig? layoutConfig;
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
    this.layoutConfig,
    this.isRemote = false,
    this.version = 1,
  });

  ResumeTemplate copyWith({
    String? localPreviewPath,
    String? baseRenderer,
    TemplateLayoutConfig? layoutConfig,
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
      layoutConfig: layoutConfig ?? this.layoutConfig,
      isRemote: isRemote ?? this.isRemote,
      version: version ?? this.version,
    );
  }
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:vitafolio/core/templates/models/resume_template.dart';

/// Displays a template's preview image from an offline cached file when available,
/// falling back to the bundled asset image.
class TemplatePreviewImage extends StatelessWidget {
  final ResumeTemplate template;
  final BoxFit fit;
  final Widget Function(BuildContext, Object, StackTrace?)? errorBuilder;

  const TemplatePreviewImage({
    super.key,
    required this.template,
    this.fit = BoxFit.contain,
    this.errorBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final localPath = template.localPreviewPath;
    if (localPath != null && localPath.isNotEmpty) {
      final file = File(localPath);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: fit,
          errorBuilder: errorBuilder,
        );
      }
    }

    return Image.asset(
      template.previewAsset,
      fit: fit,
      errorBuilder: errorBuilder,
    );
  }
}

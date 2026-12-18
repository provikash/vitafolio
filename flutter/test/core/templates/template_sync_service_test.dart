import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vitafolio/core/pdf/renderers/factory/renderer_factory.dart';
import 'package:vitafolio/core/pdf/renderers/templates/executive_pdf_renderer.dart';
import 'package:vitafolio/core/templates/models/resume_template.dart';
import 'package:vitafolio/core/templates/repository/template_repository.dart';

void main() {
  tearDown(() {
    TemplateRepository.setRemoteTemplates(const []);
  });

  test('TemplateRepository merges offline/remote templates and RendererFactory uses baseRenderer', () {
    const remoteTemplate = ResumeTemplate(
      id: 'aurora-exec',
      name: 'Aurora Executive',
      description: 'Uploaded from Super Admin',
      category: TemplateCategory.executive,
      thumbnail: 'assets/templates/previews/executive.png',
      previewAsset: 'assets/templates/previews/executive.png',
      atsRating: 5,
      accentColor: Color(0xFF1565C0),
      isDefault: false,
      baseRenderer: 'executive',
      isRemote: true,
      version: 2,
    );

    TemplateRepository.setRemoteTemplates([remoteTemplate]);

    final repo = TemplateRepository();
    final all = repo.getTemplates();
    expect(all.any((t) => t.id == 'aurora-exec'), isTrue);
    expect(repo.getTemplate('aurora-exec').name, 'Aurora Executive');

    final renderer = RendererFactory().getRenderer('aurora-exec');
    expect(renderer, isA<ExecutivePdfRenderer>());
  });
}

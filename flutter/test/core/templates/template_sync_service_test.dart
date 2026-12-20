import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vitafolio/core/pdf/renderers/factory/renderer_factory.dart';
import 'package:vitafolio/core/pdf/renderers/templates/configurable_template_pdf_renderer.dart';
import 'package:vitafolio/core/pdf/renderers/templates/executive_pdf_renderer.dart';
import 'package:vitafolio/core/templates/models/resume_template.dart';
import 'package:vitafolio/core/templates/repository/template_repository.dart';
import 'package:vitafolio/data/models/embedded/personal_information.dart';
import 'package:vitafolio/data/models/resume_model.dart';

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

  test('Uploaded template with layoutConfig uses ConfigurableTemplatePdfRenderer and generates PDF', () async {
    const configuredTemplate = ResumeTemplate(
      id: 'custom-two-col',
      name: 'Custom Two Column',
      description: 'Structured template',
      category: TemplateCategory.professional,
      thumbnail: 'assets/templates/previews/modern.png',
      previewAsset: 'assets/templates/previews/modern.png',
      atsRating: 5,
      accentColor: Color(0xFF1565C0),
      isDefault: false,
      layoutConfig: TemplateLayoutConfig(
        headerStyle: 'banner',
        columnLayout: 'two_column_left',
        skillStyle: 'chips',
      ),
      isRemote: true,
    );

    TemplateRepository.setRemoteTemplates([configuredTemplate]);

    final renderer = RendererFactory().getRenderer('custom-two-col');
    expect(renderer, isA<ConfigurableTemplatePdfRenderer>());

    final resume = ResumeModel()
      ..personalInfo = PersonalInformation(
        fullName: 'Vikash Kumar',
        jobTitle: 'Senior Engineer',
        email: 'vikash@example.com',
      );
    final doc = await renderer.render(resume);
    final bytes = await doc.save();
    expect(bytes.isNotEmpty, isTrue);
  });
}

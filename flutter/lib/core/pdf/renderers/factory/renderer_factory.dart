import 'package:vitafolio/core/pdf/renderers/base/pdf_renderer.dart';
import 'package:vitafolio/core/pdf/renderers/templates/ats_pdf_renderer.dart';
import 'package:vitafolio/core/pdf/renderers/templates/modern_pdf_renderer.dart';
import 'package:vitafolio/core/pdf/renderers/templates/minimal_pdf_renderer.dart';
import 'package:vitafolio/core/pdf/renderers/templates/executive_pdf_renderer.dart';
import 'package:vitafolio/core/pdf/renderers/templates/creative_pdf_renderer.dart';
import 'package:vitafolio/core/pdf/renderers/templates/configurable_template_pdf_renderer.dart';
import 'package:vitafolio/core/templates/repository/template_repository.dart';

class RendererFactory {
  static final RendererFactory _instance = RendererFactory._internal();

  factory RendererFactory() => _instance;

  RendererFactory._internal();

  PdfRenderer getRenderer(String templateId) {
    final template = TemplateRepository().getTemplate(templateId);
    if (template.layoutConfig != null) {
      return ConfigurableTemplatePdfRenderer(
        template: template,
        layoutConfig: template.layoutConfig!,
      );
    }
    final resolved = (template.baseRenderer ?? templateId).toLowerCase();
    if (resolved.contains('modern')) {
      return ModernPdfRenderer();
    } else if (resolved.contains('minimal')) {
      return MinimalPdfRenderer();
    } else if (resolved.contains('executive')) {
      return ExecutivePdfRenderer();
    } else if (resolved.contains('creative')) {
      return CreativePdfRenderer();
    }
    return AtsPdfRenderer();
  }
}


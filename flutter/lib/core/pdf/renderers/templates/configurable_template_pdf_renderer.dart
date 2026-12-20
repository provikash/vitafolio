import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:vitafolio/core/pdf/helpers/pdf_section_helper.dart';
import 'package:vitafolio/core/pdf/renderers/base/pdf_renderer.dart';
import 'package:vitafolio/core/templates/models/resume_template.dart';
import 'package:vitafolio/data/models/embedded/personal_information.dart';
import 'package:vitafolio/data/models/resume_model.dart';

/// Renders PDF output dynamically according to a super-admin uploaded
/// [TemplateLayoutConfig] structure so the generated resume matches the template format.
class ConfigurableTemplatePdfRenderer implements PdfRenderer {
  ConfigurableTemplatePdfRenderer({
    required this.template,
    required this.layoutConfig,
  });

  final ResumeTemplate template;
  final TemplateLayoutConfig layoutConfig;

  PdfColor get _accentPdfColor {
    final c = template.accentColor;
    return PdfColor(
      c.r,
      c.g,
      c.b,
    );
  }

  double get _marginPts {
    switch (layoutConfig.pageMargin) {
      case 'compact':
        return 26;
      case 'spacious':
        return 44;
      case 'normal':
      default:
        return 34;
    }
  }

  double _fs(double base) => base * layoutConfig.fontSizeScale;

  @override
  Future<pw.Document> render(ResumeModel resume) async {
    final pdf = pw.Document();
    final accent = _accentPdfColor;

    final sectionWidgets = <String, List<pw.Widget>>{
      'summary': _buildSummary(resume, accent),
      'experience': _buildExperience(resume, accent),
      'education': _buildEducation(resume, accent),
      'skills': _buildSkills(resume, accent),
      'projects': _buildProjects(resume, accent),
      'certifications': _buildCertifications(resume, accent),
      'languages': _buildLanguages(resume, accent),
    };

    if (layoutConfig.columnLayout == 'single_column') {
      final body = <pw.Widget>[];
      if (resume.personalInfo != null) {
        body.add(_buildHeader(resume.personalInfo!, accent));
        body.add(pw.SizedBox(height: 12));
      }
      for (final key in layoutConfig.sectionOrder) {
        final items = sectionWidgets[key];
        if (items != null && items.isNotEmpty) {
          body.addAll(items);
        }
      }

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.all(_marginPts),
          build: (_) => body,
        ),
      );
      return pdf;
    }

    // Two-column layout: sidebar sections vs main sections
    const sidebarKeys = {'skills', 'languages', 'certifications', 'education'};
    final sidebar = <pw.Widget>[];
    final mainCol = <pw.Widget>[];

    for (final key in layoutConfig.sectionOrder) {
      final items = sectionWidgets[key];
      if (items == null || items.isEmpty) continue;
      if (sidebarKeys.contains(key)) {
        sidebar.addAll(items);
      } else {
        mainCol.addAll(items);
      }
    }

    final isLeftSidebar = layoutConfig.columnLayout == 'two_column_left';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(_marginPts),
        build: (_) => [
          if (resume.personalInfo != null) ...[
            _buildHeader(resume.personalInfo!, accent),
            pw.SizedBox(height: 14),
          ],
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (isLeftSidebar) ...[
                pw.Expanded(
                  flex: 35,
                  child: pw.Container(
                    padding: const pw.EdgeInsets.only(right: 14),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: sidebar,
                    ),
                  ),
                ),
                pw.Expanded(
                  flex: 65,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: mainCol,
                  ),
                ),
              ] else ...[
                pw.Expanded(
                  flex: 65,
                  child: pw.Container(
                    padding: const pw.EdgeInsets.only(right: 14),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: mainCol,
                    ),
                  ),
                ),
                pw.Expanded(
                  flex: 35,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: sidebar,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );

    return pdf;
  }

  pw.Widget _buildHeader(PersonalInformation info, PdfColor accent) {
    final name = PdfSectionHelper.sanitizeText(info.fullName ?? '');
    final role = PdfSectionHelper.sanitizeText(info.jobTitle ?? '');
    final contactParts = [
      if (info.email?.trim().isNotEmpty == true) info.email!.trim(),
      if (info.phone?.trim().isNotEmpty == true) info.phone!.trim(),
      if (info.linkedIn?.trim().isNotEmpty == true) info.linkedIn!.trim(),
      if (info.github?.trim().isNotEmpty == true) info.github!.trim(),
    ].map(PdfSectionHelper.sanitizeText).toList();

    if (layoutConfig.headerStyle == 'banner') {
      return pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(14),
        decoration: pw.BoxDecoration(
          color: accent,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              name,
              style: pw.TextStyle(
                fontSize: _fs(20),
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
            ),
            if (role.isNotEmpty) ...[
              pw.SizedBox(height: 3),
              pw.Text(
                role,
                style: pw.TextStyle(fontSize: _fs(11), color: PdfColors.white),
              ),
            ],
            if (contactParts.isNotEmpty) ...[
              pw.SizedBox(height: 6),
              pw.Text(
                contactParts.join('  |  '),
                style: pw.TextStyle(fontSize: _fs(8.5), color: PdfColors.white),
              ),
            ],
          ],
        ),
      );
    }

    if (layoutConfig.headerStyle == 'split') {
      return pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 10),
        decoration: pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: accent, width: 1.5)),
        ),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    name,
                    style: pw.TextStyle(
                      fontSize: _fs(19),
                      fontWeight: pw.FontWeight.bold,
                      color: accent,
                    ),
                  ),
                  if (role.isNotEmpty)
                    pw.Text(
                      role,
                      style: pw.TextStyle(
                        fontSize: _fs(10.5),
                        color: PdfColors.grey700,
                      ),
                    ),
                ],
              ),
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: contactParts
                  .map(
                    (c) => pw.Text(
                      c,
                      style: pw.TextStyle(
                        fontSize: _fs(8.5),
                        color: PdfColors.grey800,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      );
    }

    final isCentered = layoutConfig.headerStyle == 'centered';
    return pw.Column(
      crossAxisAlignment:
          isCentered ? pw.CrossAxisAlignment.center : pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          name,
          style: pw.TextStyle(
            fontSize: _fs(20),
            fontWeight: pw.FontWeight.bold,
            color: accent,
          ),
        ),
        if (role.isNotEmpty) ...[
          pw.SizedBox(height: 2),
          pw.Text(
            role,
            style: pw.TextStyle(
              fontSize: _fs(11),
              color: PdfColors.grey700,
            ),
          ),
        ],
        if (contactParts.isNotEmpty) ...[
          pw.SizedBox(height: 5),
          pw.Text(
            contactParts.join('  •  '),
            textAlign: isCentered ? pw.TextAlign.center : pw.TextAlign.left,
            style: pw.TextStyle(fontSize: _fs(8.8), color: PdfColors.grey800),
          ),
        ],
        if (layoutConfig.showDividers) ...[
          pw.SizedBox(height: 8),
          pw.Divider(color: accent, thickness: 1),
        ],
      ],
    );
  }

  pw.Widget _sectionTitle(String title, PdfColor accent) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          title.toUpperCase(),
          style: pw.TextStyle(
            fontSize: _fs(10.5),
            fontWeight: pw.FontWeight.bold,
            color: accent,
            letterSpacing: 0.8,
          ),
        ),
        if (layoutConfig.showDividers)
          pw.Container(
            margin: const pw.EdgeInsets.only(top: 2, bottom: 6),
            height: 0.8,
            color: accent,
          )
        else
          pw.SizedBox(height: 5),
      ],
    );
  }

  List<pw.Widget> _buildSummary(ResumeModel resume, PdfColor accent) {
    if (!PdfSectionHelper.hasSummary(resume.professionalSummary?.summary)) {
      return const [];
    }
    return [
      _sectionTitle('Professional Summary', accent),
      pw.Text(
        PdfSectionHelper.sanitizeText(resume.professionalSummary!.summary!.trim()),
        style: pw.TextStyle(fontSize: _fs(9.3), lineSpacing: 2),
      ),
      pw.SizedBox(height: 12),
    ];
  }

  List<pw.Widget> _buildExperience(ResumeModel resume, PdfColor accent) {
    final valid = PdfSectionHelper.validExperiences(resume.experience);
    if (valid.isEmpty) return const [];
    return [
      _sectionTitle('Experience', accent),
      for (final exp in valid) ...[
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Expanded(
              child: pw.Text(
                PdfSectionHelper.sanitizeText(
                  [exp.position, exp.company]
                      .where((s) => s != null && s.trim().isNotEmpty)
                      .join(' — '),
                ),
                style: pw.TextStyle(
                  fontSize: _fs(9.8),
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.Text(
              '${_fmtDate(exp.startDate)} - ${exp.isCurrentlyWorking == true ? "Present" : _fmtDate(exp.endDate)}',
              style: pw.TextStyle(fontSize: _fs(8.8), color: PdfColors.grey700),
            ),
          ],
        ),
        if (exp.description?.trim().isNotEmpty == true) ...[
          pw.SizedBox(height: 3),
          pw.Text(
            PdfSectionHelper.sanitizeText(exp.description!.trim()),
            style: pw.TextStyle(fontSize: _fs(9), lineSpacing: 1.5),
          ),
        ],
        pw.SizedBox(height: 8),
      ],
      pw.SizedBox(height: 4),
    ];
  }

  List<pw.Widget> _buildEducation(ResumeModel resume, PdfColor accent) {
    final valid = PdfSectionHelper.validEducation(resume.education);
    if (valid.isEmpty) return const [];
    return [
      _sectionTitle('Education', accent),
      for (final edu in valid) ...[
        pw.Text(
          PdfSectionHelper.sanitizeText(
            <String?>[edu.degree, edu.fieldOfStudy]
                .whereType<String>()
                .where((s) => s.trim().isNotEmpty)
                .join(' in '),
          ),
          style: pw.TextStyle(
            fontSize: _fs(9.5),
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        if (edu.school?.trim().isNotEmpty == true)
          pw.Text(
            PdfSectionHelper.sanitizeText(edu.school!.trim()),
            style: pw.TextStyle(fontSize: _fs(9), color: PdfColors.grey800),
          ),
        pw.SizedBox(height: 6),
      ],
      pw.SizedBox(height: 6),
    ];
  }

  List<pw.Widget> _buildSkills(ResumeModel resume, PdfColor accent) {
    final raw = resume.skills ?? const [];
    final names = raw
        .map((s) => PdfSectionHelper.sanitizeText(s.name ?? ''))
        .where((s) => s.trim().isNotEmpty)
        .toList();
    if (names.isEmpty) return const [];

    pw.Widget content;
    if (layoutConfig.skillStyle == 'comma_list') {
      content = pw.Text(
        names.join(', '),
        style: pw.TextStyle(fontSize: _fs(9.2)),
      );
    } else if (layoutConfig.skillStyle == 'bullets') {
      content = pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: names
            .map(
              (n) => pw.Text(
                '- $n',
                style: pw.TextStyle(fontSize: _fs(9.2)),
              ),
            )
            .toList(),
      );
    } else {
      content = pw.Wrap(
        spacing: 5,
        runSpacing: 5,
        children: names
            .map(
              (n) => pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: accent, width: 0.7),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                ),
                child: pw.Text(
                  n,
                  style: pw.TextStyle(fontSize: _fs(8.5), color: accent),
                ),
              ),
            )
            .toList(),
      );
    }

    return [
      _sectionTitle('Skills', accent),
      content,
      pw.SizedBox(height: 12),
    ];
  }

  List<pw.Widget> _buildProjects(ResumeModel resume, PdfColor accent) {
    final valid = PdfSectionHelper.validProjects(resume.projects);
    if (valid.isEmpty) return const [];
    return [
      _sectionTitle('Projects', accent),
      for (final p in valid) ...[
        pw.Text(
          PdfSectionHelper.sanitizeText(p.projectName ?? ''),
          style: pw.TextStyle(
            fontSize: _fs(9.5),
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        if (p.description?.trim().isNotEmpty == true)
          pw.Text(
            PdfSectionHelper.sanitizeText(p.description!.trim()),
            style: pw.TextStyle(fontSize: _fs(9)),
          ),
        pw.SizedBox(height: 6),
      ],
      pw.SizedBox(height: 6),
    ];
  }

  List<pw.Widget> _buildCertifications(ResumeModel resume, PdfColor accent) {
    final valid = PdfSectionHelper.validCertifications(resume.certifications);
    if (valid.isEmpty) return const [];
    return [
      _sectionTitle('Certifications', accent),
      for (final c in valid)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: pw.Text(
            PdfSectionHelper.sanitizeText(
              <String?>[c.certificateName, c.organization]
                  .whereType<String>()
                  .where((s) => s.trim().isNotEmpty)
                  .join(' - '),
            ),
            style: pw.TextStyle(fontSize: _fs(9)),
          ),
        ),
      pw.SizedBox(height: 10),
    ];
  }

  List<pw.Widget> _buildLanguages(ResumeModel resume, PdfColor accent) {
    final valid = PdfSectionHelper.validLanguages(resume.languages);
    if (valid.isEmpty) return const [];
    return [
      _sectionTitle('Languages', accent),
      pw.Text(
        valid
            .map(
              (l) => PdfSectionHelper.sanitizeText(
                '${l.language ?? ''} (${l.proficiency.name})',
              ),
            )
            .join(', '),
        style: pw.TextStyle(fontSize: _fs(9)),
      ),
      pw.SizedBox(height: 10),
    ];
  }

  String _fmtDate(DateTime? d) {
    if (d == null) return '';
    return '${d.year}-${d.month.toString().padLeft(2, '0')}';
  }
}

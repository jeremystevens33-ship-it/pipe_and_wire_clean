import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'pw_pdf_style.dart';

// A narrow portrait sheet keeps the type readable at phone-width zoom.
const jobMaterialsPageFormat =
    PdfPageFormat(6 * PdfPageFormat.inch, 11 * PdfPageFormat.inch);

class JobMaterialPrintRow {
  const JobMaterialPrintRow(
      {required this.quantity,
      required this.unit,
      required this.size,
      required this.name,
      this.details = ''});
  final String quantity, unit, size, name, details;
}

class JobMaterialPrintGroup {
  const JobMaterialPrintGroup(
      {required this.title, required this.location, required this.rows});
  final String title, location;
  final List<JobMaterialPrintRow> rows;
}

/// Use ordinary spaces and let the receiving messaging app wrap long lines.
String formatJobMaterialsText(
    List<JobMaterialPrintRow> rows, String preparedDate) {
  final summary = StringBuffer('JOB MATERIALS\n$preparedDate\n\n');
  String clean(String value) => value.trim().replaceAll(RegExp(r'\s+'), ' ');
  for (final row in rows) {
    final unit = clean(row.unit).toLowerCase();
    final each = unit == 'ea' || unit == 'each' || unit.isEmpty;
    final quantity = clean(row.quantity);
    final count = quantity.isEmpty || quantity == 'TBD'
        ? 'TBD'
        : [quantity, if (!each) unit].join(' ');
    var name = clean(row.name);
    if (each && (double.tryParse(quantity) ?? 0) > 1) {
      name = name.replaceFirstMapped(
          RegExp(
              r'\b(connector|coupling|strap|adapter|bend|hub|pigtail|washer|fixture|sign|anchor|nut|screw|box)$',
              caseSensitive: false),
          (match) =>
              '${match[0]}${match[0]!.toLowerCase() == 'box' ? 'es' : 's'}');
    }
    final description =
        [clean(row.size), name].where((part) => part.isNotEmpty).join(' ');
    final details = row.details
        .split('\n')
        .map(clean)
        .where((part) => part.isNotEmpty)
        .join(', ');
    summary.writeln(
        '($count) $description${details.isEmpty ? '' : ' ($details)'}'
            .toUpperCase());
    summary.writeln();
  }
  return summary.toString().trimRight();
}

Future<Uint8List> buildJobMaterialsPdf(
    {required String jobName,
    required String preparedDate,
    required List<JobMaterialPrintGroup> groups}) async {
  final nonempty = groups.where((group) => group.rows.isNotEmpty).toList();
  if (nonempty.isEmpty)
    throw const FormatException('Add materials before sharing.');
  final document =
      pw.Document(title: 'Pipe & Wire - Job Materials', author: 'Pipe & Wire');

  pw.Widget cell(String text, {bool bold = false, bool heading = false}) =>
      pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          child: pw.Text(pwPdfText(text.isEmpty ? '-' : text),
              style: pw.TextStyle(
                  fontSize: heading ? 13 : 17,
                  fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                  color: heading ? PdfColors.white : pwPdfCharcoal)));

  pw.Widget materialCell(JobMaterialPrintRow row) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child:
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text(pwPdfText(row.name),
            style: const pw.TextStyle(fontSize: 17, color: pwPdfCharcoal)),
        if (row.details.trim().isNotEmpty) ...[
          pw.SizedBox(height: 3),
          pw.Text(pwPdfText(row.details),
              style: const pw.TextStyle(fontSize: 14, color: pwPdfMuted)),
        ],
      ]));

  pw.Widget table(JobMaterialPrintGroup group) => pw.Table(
      columnWidths: const {
        0: pw.FlexColumnWidth(1.1),
        1: pw.FlexColumnWidth(1.1),
        2: pw.FlexColumnWidth(3.0),
      },
      border: const pw.TableBorder(
          horizontalInside: pw.BorderSide(color: pwPdfRule, width: .5),
          bottom: pw.BorderSide(color: pwPdfRule, width: .5)),
      children: [
        pw.TableRow(
            repeat: true,
            decoration: const pw.BoxDecoration(color: pwPdfCharcoal),
            children: [
              for (final label in ['QTY', 'SIZE'])
                cell(label, bold: true, heading: true),
              cell('MATERIAL', bold: true, heading: true),
            ]),
        for (var index = 0; index < group.rows.length; index++)
          pw.TableRow(
              decoration: pw.BoxDecoration(
                  color: index.isOdd ? pwPdfTint : PdfColors.white),
              children: [
                cell(
                    [
                      group.rows[index].quantity,
                      if (![
                        'ea',
                        'each'
                      ].contains(group.rows[index].unit.toLowerCase().trim()))
                        group.rows[index].unit
                    ].join(' ').trim(),
                    bold: true),
                cell(group.rows[index].size, bold: true),
                materialCell(group.rows[index]),
              ]),
      ]);

  document.addPage(pw.MultiPage(
    pageFormat: jobMaterialsPageFormat,
    margin: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    maxPages: 500,
    header: (context) =>
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      if (context.pageNumber == 1)
        pwPdfHeader('Job Materials',
            subtitle: jobName.trim(), date: preparedDate)
      else ...[
        pw.Text('Job Materials - continued',
            style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: pwPdfCharcoal)),
        if (jobName.trim().isNotEmpty)
          pw.Text(pwPdfText(jobName.trim()),
              style: const pw.TextStyle(fontSize: 11, color: pwPdfMuted)),
        pw.Divider(color: pwPdfRule, height: 7),
      ],
      pw.SizedBox(height: 7),
    ]),
    footer: (context) => pwPdfFooter(context.pageNumber),
    build: (_) => [
      for (final group in nonempty) ...[
        pw.NewPage(freeSpace: 105),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: pw.BoxDecoration(
              color: pwPdfRed, borderRadius: pw.BorderRadius.circular(3)),
          child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                    flex: 3,
                    child: pw.Text(pwPdfText(group.title),
                        style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold))),
                if (group.location.trim().isNotEmpty &&
                    !RegExp(
                            r'(^|\W)' +
                                RegExp.escape(group.location.trim()) +
                                r'($|\W)',
                            caseSensitive: false)
                        .hasMatch(group.title)) ...[
                  pw.SizedBox(width: 8),
                  pw.Expanded(
                      flex: 2,
                      child: pw.Text(pwPdfText(group.location),
                          textAlign: pw.TextAlign.right,
                          style: const pw.TextStyle(
                              color: PdfColors.white, fontSize: 12))),
                ],
              ]),
        ),
        table(group),
        pw.SizedBox(height: 9),
      ],
    ],
  ));
  return document.save();
}

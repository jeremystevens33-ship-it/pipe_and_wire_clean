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

const jobMaterialsTextColumns = 36;

/// Figure spaces approximate digit widths in proportional messaging fonts and
/// preserve a fixed-width column in the in-app preview.
String formatJobMaterialsText(
    List<JobMaterialPrintRow> rows, String preparedDate) {
  if (rows.isEmpty) return 'Job Materials\n$preparedDate';
  final quantities = rows
      .map((row) => row.quantity == 'TBD'
          ? 'Qty TBD'
          : '${row.quantity} ${row.unit}'.trim())
      .toList();
  final quantityWidth = quantities
      .map((quantity) => quantity.length)
      .reduce((a, b) => a > b ? a : b);
  final indent = '\u2007' * (quantityWidth + 5);
  final descriptionWidth = (jobMaterialsTextColumns - indent.length)
      .clamp(18, jobMaterialsTextColumns);
  final summary = StringBuffer('Job Materials\n$preparedDate\n\n');

  void writeWrapped(String value, String prefix) {
    var line = '';
    for (final word in value.trim().split(RegExp(r'\s+'))) {
      if (line.isNotEmpty && line.length + word.length + 1 > descriptionWidth) {
        summary.writeln('$prefix$line');
        prefix = indent;
        line = '';
      }
      line = line.isEmpty ? word : '$line $word';
    }
    if (line.isNotEmpty) summary.writeln('$prefix$line');
  }

  for (var i = 0; i < rows.length; i++) {
    final row = rows[i];
    final description = [if (row.size.isNotEmpty) row.size, row.name].join(' ');
    final quantity = quantities[i].padRight(quantityWidth, '\u2007');
    writeWrapped(description, '• $quantity — ');
    for (final detail in row.details.split('\n')) {
      if (detail.trim().isNotEmpty) writeWrapped(detail, indent);
    }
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
                  color: heading ? pwPdfMuted : pwPdfCharcoal)));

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
            decoration: const pw.BoxDecoration(color: pwPdfTint),
            children: [
              for (final label in ['QTY', 'SIZE'])
                cell(label, bold: true, heading: true),
              cell('MATERIAL / ${group.title}', bold: true, heading: true),
            ]),
        for (var index = 0; index < group.rows.length; index++)
          pw.TableRow(
              decoration: pw.BoxDecoration(
                  color: index.isOdd ? pwPdfTint : PdfColors.white),
              children: [
                cell(
                    '${group.rows[index].quantity} ${group.rows[index].unit}'
                        .trim(),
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
                if (group.location.trim().isNotEmpty) ...[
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

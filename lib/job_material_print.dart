import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'pw_pdf_style.dart';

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
          padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 7),
          child: pw.Text(pwPdfText(text.isEmpty ? '-' : text),
              style: pw.TextStyle(
                  fontSize: heading ? 9 : 10,
                  fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                  color: heading ? pwPdfMuted : pwPdfCharcoal)));

  pw.Widget table(JobMaterialPrintGroup group) => pw.Table(
      columnWidths: const {
        0: pw.FlexColumnWidth(0.8),
        1: pw.FlexColumnWidth(0.65),
        2: pw.FlexColumnWidth(1.25),
        3: pw.FlexColumnWidth(2.5),
        4: pw.FlexColumnWidth(2),
      },
      border: const pw.TableBorder(
          horizontalInside: pw.BorderSide(color: pwPdfRule, width: .5),
          bottom: pw.BorderSide(color: pwPdfRule, width: .5)),
      children: [
        pw.TableRow(
            repeat: true,
            decoration: const pw.BoxDecoration(color: pwPdfTint),
            children: [
              for (final label in ['QTY', 'UNIT', 'SIZE'])
                cell(label, bold: true, heading: true),
              cell('MATERIAL\n${group.title}', bold: true, heading: true),
              cell(
                  group.location.trim().isEmpty
                      ? 'DETAILS'
                      : 'DETAILS\n${group.location}',
                  bold: true,
                  heading: true),
            ]),
        for (var index = 0; index < group.rows.length; index++)
          pw.TableRow(
              decoration: pw.BoxDecoration(
                  color: index.isOdd ? pwPdfTint : PdfColors.white),
              children: [
                cell(group.rows[index].quantity, bold: true),
                cell(group.rows[index].unit),
                cell(group.rows[index].size, bold: true),
                cell(group.rows[index].name),
                cell(group.rows[index].details),
              ]),
      ]);

  document.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.letter,
    margin: const pw.EdgeInsets.all(36),
    maxPages: 500,
    header: (_) => pw.Column(children: [
      pwPdfHeader('Job Materials',
          subtitle: jobName.trim(), date: preparedDate),
      pw.SizedBox(height: 12),
    ]),
    footer: (context) => pwPdfFooter(context.pageNumber),
    build: (_) => [
      for (final group in nonempty) ...[
        pw.NewPage(freeSpace: 115),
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
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold))),
                if (group.location.trim().isNotEmpty) ...[
                  pw.SizedBox(width: 8),
                  pw.Expanded(
                      flex: 2,
                      child: pw.Text(pwPdfText(group.location),
                          textAlign: pw.TextAlign.right,
                          style: const pw.TextStyle(
                              color: PdfColors.white, fontSize: 9))),
                ],
              ]),
        ),
        table(group),
        pw.SizedBox(height: 13),
      ],
    ],
  ));
  return document.save();
}

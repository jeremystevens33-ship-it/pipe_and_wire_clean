import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class PwReportSection {
  const PwReportSection(this.title, this.lines);
  final String title;
  final List<String> lines;
}

String _plain(String text) => text
    .replaceAll('³', '^3')
    .replaceAll('Ø', 'phase')
    .replaceAll('·', ' | ')
    .replaceAll('–', '-')
    .replaceAll('—', '-')
    .replaceAll(RegExp(r'[^\x20-\x7E\n]'), '');

Future<Uint8List> buildPwReport(String title, List<PwReportSection> sections,
    {String? subtitle, Uint8List? diagram}) async {
  final doc = pw.Document(title: title, author: 'Pipe & Wire');
  if (diagram != null) {
    doc.addPage(pw.Page(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(32),
        build: (_) => pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('PW  ${_plain(title)}',
                      style: pw.TextStyle(
                          fontSize: 22, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 10),
                  pw.Text('Box View - current view',
                      style: const pw.TextStyle(fontSize: 11)),
                  pw.SizedBox(height: 12),
                  pw.Expanded(
                      child: pw.Center(
                          child: pw.Image(pw.MemoryImage(diagram),
                              fit: pw.BoxFit.contain))),
                  pw.SizedBox(height: 10),
                  pw.Text(
                      'Pipe & Wire | Inventory and connection details follow.',
                      style: const pw.TextStyle(fontSize: 9)),
                ])));
  }
  doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.letter,
      maxPages: 100,
      margin: const pw.EdgeInsets.all(32),
      header: (_) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 12),
          child: pw.Row(children: [
            pw.Text('PW',
                style: pw.TextStyle(
                    fontSize: 23,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.red800)),
            pw.SizedBox(width: 12),
            pw.Expanded(
                child: pw.Text(_plain(title),
                    style: pw.TextStyle(
                        fontSize: 18, fontWeight: pw.FontWeight.bold))),
          ])),
      footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
              'Pipe & Wire | ${context.pageNumber} / ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 9))),
      build: (_) => [
            if (subtitle != null)
              pw.Text(_plain(subtitle),
                  style: const pw.TextStyle(fontSize: 10)),
            for (final section in sections) ...[
              pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.SizedBox(height: 14),
                    pw.Text(_plain(section.title),
                        style: pw.TextStyle(
                            fontSize: 13, fontWeight: pw.FontWeight.bold)),
                    pw.Divider(color: PdfColors.grey400),
                    for (final line in section.lines.take(2))
                      pw.Padding(
                          padding: const pw.EdgeInsets.only(bottom: 5),
                          child: pw.Text(_plain(line),
                              style: const pw.TextStyle(fontSize: 10))),
                  ]),
              for (final line in section.lines.skip(2))
                pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 5),
                    child: pw.Text(_plain(line),
                        style: const pw.TextStyle(fontSize: 10))),
            ],
          ]));
  return doc.save();
}

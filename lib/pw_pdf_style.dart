import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

const pwPdfCharcoal = PdfColor.fromInt(0xFF202124);
const pwPdfRed = PdfColor.fromInt(0xFFC5222A);
const pwPdfMuted = PdfColor.fromInt(0xFF585E66);
const pwPdfTint = PdfColor.fromInt(0xFFF4EFEF);
const pwPdfRule = PdfColor.fromInt(0xFFDDD5D5);

String pwPdfText(String text) => text
    .replaceAll('\u2033', '"')
    .replaceAll('\u2032', "'")
    .replaceAll('\u00d7', ' x ')
    .replaceAll('\u2014', '-')
    .replaceAll('\u2013', '-')
    .replaceAll('\u2018', "'")
    .replaceAll('\u2019', "'")
    .replaceAll('\u201c', '"')
    .replaceAll('\u201d', '"');

pw.Widget pwPdfHeader(String title, {String subtitle = '', String date = ''}) =>
    pw.Container(
      decoration: const pw.BoxDecoration(
          color: pwPdfCharcoal,
          border: pw.Border(left: pw.BorderSide(color: pwPdfRed, width: 6))),
      padding: const pw.EdgeInsets.fromLTRB(18, 12, 18, 12),
      child:
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text('PIPE & WIRE',
              style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white)),
          if (date.isNotEmpty)
            pw.Text(pwPdfText(date),
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.white)),
        ]),
        pw.SizedBox(height: 5),
        pw.Text(pwPdfText(title),
            style: pw.TextStyle(
                fontSize: 25,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white)),
        if (subtitle.isNotEmpty) ...[
          pw.SizedBox(height: 4),
          pw.Text(pwPdfText(subtitle),
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.white)),
        ],
      ]),
    );

pw.Widget pwPdfFooter(int page, {String note = ''}) => pw.Column(children: [
      pw.Divider(color: pwPdfRule, height: 8),
      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Expanded(
            child: pw.Text(note.isEmpty ? 'PIPE & WIRE' : pwPdfText(note),
                style: const pw.TextStyle(fontSize: 8, color: pwPdfMuted))),
        pw.Text('Page $page',
            style: const pw.TextStyle(fontSize: 9, color: pwPdfMuted)),
      ]),
    ]);

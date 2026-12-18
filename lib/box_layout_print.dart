import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'pw_pdf_preview.dart';
import 'pw_pdf_style.dart';

/// A measured snapshot: exporting never changes the editable layout.
class BoxPrintRow {
  const BoxPrintRow(
      {required this.id,
      required this.type,
      required this.sizes,
      required this.ods,
      required this.centers,
      required this.start,
      required this.face,
      required this.support,
      this.hasStrut = true});
  final int id;
  final String type, support;
  final List<String> sizes;
  final List<double> ods, centers;
  final double start, face;
  final bool hasStrut;
}

String boxPrintInches(double value) {
  final ticks = (value.abs() * 16).round();
  final whole = ticks ~/ 16, remainder = ticks % 16;
  final sign = value < 0 ? '-' : '';
  if (remainder == 0) return '$sign$whole"';
  final divisor = remainder.gcd(16);
  return '$sign${whole == 0 ? '' : '$whole '}${remainder ~/ divisor}/${16 ~/ divisor}"';
}

int _examplePipe(BoxPrintRow row, int begin, int end) {
  var index = begin;
  for (var i = begin + 1; i < end; i++) {
    if (row.ods[i] > row.ods[index]) index = i;
  }
  return index;
}

Future<Uint8List> buildBoxLayoutPdf(
    {required double width,
    required double depth,
    required bool autoDepth,
    required List<BoxPrintRow> rows,
    bool showStruts = true,
    String? warning}) async {
  if (!width.isFinite ||
      width <= 0 ||
      !depth.isFinite ||
      depth <= 0 ||
      rows.isEmpty) {
    throw const FormatException('Complete the box dimensions before printing.');
  }
  for (final r in rows) {
    if (r.sizes.isEmpty ||
        r.sizes.length != r.ods.length ||
        r.sizes.length != r.centers.length ||
        !r.start.isFinite ||
        !r.face.isFinite ||
        r.ods.any((d) => !d.isFinite || d <= 0) ||
        r.centers.any((x) => !x.isFinite)) {
      throw const FormatException(
          'Complete all conduit sizes before printing.');
    }
  }
  final doc =
      pw.Document(title: 'Pipe & Wire - Box Layout', author: 'Pipe & Wire');
  final left = math.min(
      0.0,
      rows
          .expand((r) =>
              List.generate(r.ods.length, (i) => r.centers[i] - r.ods[i] / 2))
          .reduce(math.min));
  final right = math.max(
      width,
      rows
          .expand((r) =>
              List.generate(r.ods.length, (i) => r.centers[i] + r.ods[i] / 2))
          .reduce(math.max));

  pw.Widget drawing(BoxPrintRow row, int begin, int end) {
    const plotWidth = 708.0, height = 236.0;
    final detail = begin > 0 || end < row.sizes.length;
    final pipeEdges = [
      for (var i = begin; i < end; i++) ...[
        row.centers[i] - row.ods[i] / 2,
        row.centers[i] + row.ods[i] / 2,
      ]
    ];
    final minX = detail ? pipeEdges.reduce(math.min) - .5 : left;
    final maxX = detail ? pipeEdges.reduce(math.max) + .5 : right;
    final front = row.face + row.ods.reduce(math.max);
    final drawingDepth =
        math.max(detail ? math.min(depth, 4.0) : depth, front + .25);
    final visibleDepth = math.min(depth, drawingDepth);
    final scale = math.min(600 / math.max(1, maxX - minX), 153 / drawingDepth);
    final originX = (plotWidth - (maxX - minX) * scale) / 2 - minX * scale;
    const baseY = 194.0;
    final topY = baseY - visibleDepth * scale;
    final faceY = baseY - row.face * scale;
    final boxLeft = originX + math.max(0.0, minX) * scale;
    final boxRight = originX + math.min(width, maxX) * scale;
    final children = <pw.Widget>[];

    void line(double x1, double y1, double x2, double y2,
        {PdfColor color = pwPdfMuted, double thickness = .65}) {
      children.add(pw.Positioned(
        left: math.min(x1, x2),
        top: math.min(y1, y2),
        child: pw.Container(
            width: math.max(thickness, (x2 - x1).abs()),
            height: math.max(thickness, (y2 - y1).abs()),
            color: color),
      ));
    }

    void label(String text, double x, double y,
        {double size = 10, double width = 64, PdfColor color = pwPdfCharcoal}) {
      children.add(pw.Positioned(
        left: (x - width / 2).clamp(0.0, plotWidth - width).toDouble(),
        top: y,
        child: pw.SizedBox(
            width: width,
            child: pw.Text(pwPdfText(text),
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                    fontSize: size,
                    fontWeight: pw.FontWeight.bold,
                    color: color))),
      ));
    }

    if (boxRight > boxLeft) {
      children.add(pw.Positioned(
          left: boxLeft,
          top: topY,
          child: pw.Container(
            width: boxRight - boxLeft,
            height: visibleDepth * scale,
            decoration: pw.BoxDecoration(
                color: pwPdfTint, border: pw.Border.all(color: pwPdfRule)),
          )));
      final band = (row.face - row.start) * scale;
      if (showStruts && row.hasStrut && band > 0) {
        children.add(pw.Positioned(
            left: boxLeft,
            top: faceY,
            child: pw.Container(
              width: boxRight - boxLeft,
              height: band,
              color: PdfColors.grey300,
            )));
      }
      line(boxLeft, baseY, boxRight, baseY,
          thickness: 1.2, color: pwPdfCharcoal);
      label('BACK OF BOX', boxLeft + 46, baseY + 4, size: 8, width: 92);
      if (!detail) {
        line(boxLeft, baseY + 23, boxRight, baseY + 23);
        for (final x in [boxLeft, boxRight]) line(x, baseY + 19, x, baseY + 27);
        label('BOX WIDTH ${boxPrintInches(width)}', (boxLeft + boxRight) / 2,
            baseY + 26,
            size: 8, width: 130);
      }
    }
    var nearest = double.infinity;
    for (var i = begin + 1; i < end; i++) {
      nearest = math.min(
          nearest, (row.centers[i] - row.centers[i - 1]).abs() * scale);
    }
    final showTopMarks = nearest >= 58;
    for (var i = begin; i < end; i++) {
      final x = originX + row.centers[i] * scale;
      final diameter = row.ods[i] * scale;
      line(x, showTopMarks ? 34 : 21, x, faceY - diameter, color: pwPdfRed);
      children.add(pw.Positioned(
        left: x - diameter / 2,
        top: faceY - diameter,
        child: pw.Container(
            width: diameter,
            height: diameter,
            alignment: pw.Alignment.center,
            decoration: pw.BoxDecoration(
                color: PdfColors.white,
                shape: pw.BoxShape.circle,
                border: pw.Border.all(color: pwPdfCharcoal, width: 1.2)),
            child: pw.FittedBox(
                fit: pw.BoxFit.scaleDown,
                child: pw.Text(pwPdfText(row.sizes[i]),
                    style: pw.TextStyle(
                        fontSize: math.min(11, math.max(7, diameter / 4)),
                        fontWeight: pw.FontWeight.bold)))),
      ));
      if (showTopMarks)
        label(boxPrintInches(row.centers[i]), x, 6,
            size: 10, width: 62, color: pwPdfRed);
      label('P${i + 1}', x, showTopMarks ? 21 : 6,
          size: 8, width: 22, color: pwPdfMuted);
    }
    return pw.Container(
        width: plotWidth,
        height: height,
        decoration: pw.BoxDecoration(
            border: pw.Border.all(color: pwPdfRule),
            borderRadius: pw.BorderRadius.circular(4)),
        child: pw.Stack(children: children));
  }

  pw.Widget marksTable(BoxPrintRow row, int begin, int end) {
    final headings = [
      'Pipe',
      'Conduit size',
      'Left edge to center',
      'Back of box to center'
    ];
    final values = [
      [for (var i = begin; i < end; i++) 'P${i + 1}'],
      row.sizes.sublist(begin, end),
      [for (var i = begin; i < end; i++) boxPrintInches(row.centers[i])],
      [
        for (var i = begin; i < end; i++)
          boxPrintInches(row.face + row.ods[i] / 2)
      ],
    ];
    return pw.Table(
      columnWidths: const {0: pw.FixedColumnWidth(145)},
      defaultColumnWidth: const pw.FlexColumnWidth(),
      border: const pw.TableBorder(
          horizontalInside: pw.BorderSide(color: pwPdfRule, width: .5),
          verticalInside: pw.BorderSide(color: pwPdfRule, width: .5)),
      children: [
        for (var r = 0; r < headings.length; r++)
          pw.TableRow(
            decoration: pw.BoxDecoration(
                color: r == 0
                    ? pwPdfCharcoal
                    : r.isOdd
                        ? PdfColors.white
                        : pwPdfTint),
            children: [
              for (final value in [headings[r], ...values[r]])
                pw.Padding(
                  padding:
                      const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 5),
                  child: pw.Text(pwPdfText(value),
                      textAlign: value == headings[r]
                          ? pw.TextAlign.left
                          : pw.TextAlign.center,
                      style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: r == 0 ? PdfColors.white : pwPdfCharcoal)),
                )
            ],
          )
      ],
    );
  }

  var page = 0;
  for (final r in rows) {
    // Up to eight centers per drawing; closer marks get fewer per sheet.
    var chunk = 8;
    final baseScale = math.min(600 / (right - left),
        153 / math.max(depth, r.face + r.ods.reduce(math.max) + .25));
    for (var i = 1; i < r.centers.length; i++) {
      if ((r.centers[i] - r.centers[i - 1]).abs() * baseScale < 46)
        chunk = math.min(chunk, 4);
      if ((r.centers[i] - r.centers[i - 1]).abs() * baseScale < 20) chunk = 1;
    }
    for (var offset = 0; offset < r.sizes.length; offset += chunk) {
      final begin = offset, end = math.min(offset + chunk, r.sizes.length);
      final example = _examplePipe(r, begin, end);
      final allowance = r.face > r.start
          ? ', including the ${r.hasStrut ? 'strut' : 'offset'}'
          : '';
      final exampleText = 'Example shown: Conduit ${example + 1}\'s center is '
          '${boxPrintInches(r.centers[example])} from the left edge and '
          '${boxPrintInches(r.face + r.ods[example] / 2)} from the back of the box$allowance.';
      final currentPage = ++page;
      doc.addPage(pw.Page(
          pageFormat: PdfPageFormat.letter.landscape,
          margin: const pw.EdgeInsets.all(42),
          build: (_) => pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pwPdfHeader('Box Layout',
                        subtitle:
                            'Row ${r.id}  |  ${r.type}  |  ${r.sizes.length} conduits${begin > 0 || end < r.sizes.length ? '  |  Pipes ${begin + 1}-$end' : ''}'),
                    pw.SizedBox(height: 9),
                    pw.Text(
                        'BOX WIDTH  ${boxPrintInches(width)}    |    ${autoDepth ? 'AUTO PREVIEW DEPTH' : 'DEPTH'}  ${boxPrintInches(depth)}    |    ${pwPdfText(r.support)}',
                        style: pw.TextStyle(
                            fontSize: 11, fontWeight: pw.FontWeight.bold)),
                    pw.Text(
                        'Measure pipe centers from the LEFT BOX EDGE and BACK OF BOX using the table below.',
                        style: const pw.TextStyle(fontSize: 11)),
                    pw.SizedBox(height: 6),
                    drawing(r, begin, end),
                    pw.SizedBox(height: 5),
                    pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('CENTER MARKS',
                              style: pw.TextStyle(
                                  fontSize: 12,
                                  color: pwPdfRed,
                                  fontWeight: pw.FontWeight.bold)),
                          pw.Text('Pull the tape from the left edge once.',
                              style: const pw.TextStyle(
                                  fontSize: 9, color: pwPdfMuted)),
                        ]),
                    pw.SizedBox(height: 4),
                    marksTable(r, begin, end),
                    pw.SizedBox(height: 5),
                    pw.Text(exampleText,
                        style: const pw.TextStyle(fontSize: 9)),
                    if (warning != null)
                      pw.Text(pwPdfText(warning),
                          style: const pw.TextStyle(
                              fontSize: 10, color: pwPdfRed)),
                    pw.Spacer(),
                    pwPdfFooter(currentPage,
                        note:
                            'Not to scale - use shown dimensions. All measurements in inches.'),
                  ])));
    }
  }
  return doc.save();
}

class BoxLayoutPrintPreview extends StatelessWidget {
  const BoxLayoutPrintPreview({super.key, required this.bytes});
  final Uint8List bytes;
  @override
  Widget build(BuildContext context) => PwPdfPreview(
      bytes: bytes,
      filename: 'pipe-and-wire-box-layout.pdf',
      pageFormat: PdfPageFormat.letter.landscape,
      closeKey: const ValueKey('box-print-close'),
      doneKey: const ValueKey('box-print-done'));
}

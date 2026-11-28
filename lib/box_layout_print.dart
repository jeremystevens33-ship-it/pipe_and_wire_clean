import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'pw_pdf_preview.dart';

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

String _printText(String value) => value
    .replaceAll('\u2033', '"')
    .replaceAll('\u00d7', ' x ')
    .replaceAll('\u2014', '-')
    .replaceAll('\u2013', '-')
    .replaceAll('\u2019', "'");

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
    const plotWidth = 708.0, height = 355.0;
    final detail = begin > 0 || end < row.sizes.length;
    final minX = detail
        ? math.max(
            0.0,
            row.centers.sublist(begin, end).reduce(math.min) -
                row.ods.sublist(begin, end).reduce(math.max))
        : left;
    final maxX = detail
        ? row.centers.sublist(begin, end).reduce(math.max) +
            row.ods.sublist(begin, end).reduce(math.max)
        : right;
    final front = row.face + row.ods.reduce(math.max);
    final drawingDepth = math.max(depth, front + .25);
    final scale = math.min(600 / math.max(1, maxX - minX), 240 / drawingDepth);
    final originX = 54 - minX * scale;
    var nearest = double.infinity;
    for (var i = begin + 1; i < end; i++) {
      nearest = math.min(nearest, (row.centers[i] - row.centers[i - 1]).abs());
    }
    final markWidth = nearest * scale < 46 ? 30.0 : 46.0;
    final markFont = markWidth == 30 ? 8.0 : 10.0;
    final drawnWidth = (maxX - minX) * scale;
    final baseY = 180 + drawingDepth * scale / 2;
    final topY = baseY - depth * scale;
    final rulerY = baseY - drawingDepth * scale - 24;
    final faceY = baseY - row.face * scale;
    final band =
        showStruts && row.hasStrut ? (row.face - row.start) * scale : 0.0;
    final example = _examplePipe(row, begin, end);
    final children = <pw.Widget>[];
    void line(double x1, double y1, double x2, double y2,
        {double thickness = .8}) {
      children.add(pw.Positioned(
          left: math.min(x1, x2),
          top: math.min(y1, y2),
          child: pw.Container(
              width: math.max(thickness, (x2 - x1).abs()),
              height: math.max(thickness, (y2 - y1).abs()),
              color: PdfColors.grey600)));
    }

    void label(String text, double x, double y,
        {double size = 12, double width = 60}) {
      children.add(pw.Positioned(
          left: (x - width / 2).clamp(0, plotWidth - width).toDouble(),
          top: y,
          child: pw.Container(
              width: width,
              alignment: pw.Alignment.center,
              color: PdfColors.white,
              padding: const pw.EdgeInsets.symmetric(vertical: 2),
              child: pw.Text(_printText(text),
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                      fontSize: size, fontWeight: pw.FontWeight.bold)))));
    }

    children.add(pw.Positioned(
        left: 54,
        top: topY,
        child: pw.Container(
            width: drawnWidth,
            height: depth * scale,
            decoration: pw.BoxDecoration(
                color: PdfColors.grey300,
                border: pw.Border.all(color: PdfColors.grey700, width: 1.1)))));
    if (band > 0)
      children.add(pw.Positioned(
          left: 54,
          top: faceY,
          child: pw.Container(
              width: drawnWidth, height: band, color: PdfColors.grey400)));
    final lastX = originX + row.centers[end - 1] * scale;
    line(54, rulerY, lastX, rulerY);
    line(54, rulerY - 10, 54, rulerY + 10, thickness: 2);
    for (var i = begin; i < end; i++) {
      final x = originX + row.centers[i] * scale;
      final diameter = row.ods[i] * scale;
      final centerY = faceY - diameter / 2;
      line(x, rulerY + 12, x, faceY - diameter);
      line(x, centerY, x, baseY);
      line(x - 4, baseY, x + 4, baseY, thickness: 1.2);
      children.add(pw.Positioned(
          left: x - diameter / 2,
          top: faceY - diameter,
          child: pw.Container(
              width: diameter,
              height: diameter,
              alignment:
                  i == example ? pw.Alignment.topCenter : pw.Alignment.center,
              padding: i == example
                  ? pw.EdgeInsets.only(top: math.max(1, diameter / 2 - 17))
                  : pw.EdgeInsets.zero,
              decoration: pw.BoxDecoration(
                  color: PdfColors.white,
                  shape: pw.BoxShape.circle,
                  border: pw.Border.all(color: PdfColors.black, width: 1.3)),
              child: pw.Text(_printText(row.sizes[i]).replaceAll('"', ''),
                  style: pw.TextStyle(
                      fontSize: math.min(15, math.max(8, diameter / 4)),
                      fontWeight: pw.FontWeight.bold)))));
      label(boxPrintInches(row.centers[i]), x, rulerY - 10,
          size: markFont,
          width: math.min(markWidth,
              boxPrintInches(row.centers[i]).length * markFont * .5 + 6));
      label(boxPrintInches(row.face + row.ods[i] / 2), x,
          band > 0 ? faceY + band / 2 - 8 : baseY + 3,
          size: markFont, width: markWidth);
      if (i == example) {
        // One complete measuring example from the box-back datum to pipe center.
        line(54, centerY, x, centerY, thickness: 1.3);
        line(x, centerY, x, baseY, thickness: 1.3);
        line(54, centerY - 5, 54, centerY + 5, thickness: 1.3);
        label(_printText(row.sizes[i]).replaceAll('"', ''), x,
            centerY - math.min(20, diameter / 2 - 2),
            size: math.min(12, math.max(8, diameter / 4)),
            width: math.min(50, math.max(18, diameter * .55)));
        label(boxPrintInches(row.face + row.ods[i] / 2), x,
            band > 0 ? faceY + band / 2 - 8 : baseY + 3,
            size: markFont, width: markWidth);
      }
    }
    if (!detail) {
      line(54, baseY + 17, 54 + drawnWidth, baseY + 17);
      line(54, baseY + 11, 54, baseY + 23);
      line(54 + drawnWidth, baseY + 11, 54 + drawnWidth, baseY + 23);
    }
    label('BOX WIDTH ${boxPrintInches(width)}${detail ? ' (full box)' : ''}',
        54 + drawnWidth / 2, baseY + 8,
        size: 10, width: 126);
    if (band > 0) {
      final rightX = 54 + drawnWidth + 21;
      final startY = baseY - row.start * scale;
      line(rightX, faceY, rightX, startY, thickness: 1.1);
      line(rightX - 7, faceY, rightX + 7, faceY, thickness: 1.3);
      line(rightX - 7, startY, rightX + 7, startY, thickness: 1.3);
      label('STRUT\n${boxPrintInches(row.face - row.start)}', rightX,
          (faceY + startY) / 2 - 10,
          size: 8, width: 46);
    }
    final exampleCenterY = baseY - (row.face + row.ods[example] / 2) * scale;
    line(26, baseY, 26, exampleCenterY, thickness: 1.2);
    line(19, baseY, 33, baseY, thickness: 1.8);
    line(19, exampleCenterY, 33, exampleCenterY, thickness: 1.8);
    label(boxPrintInches(row.face + row.ods[example] / 2), 25,
        (baseY + exampleCenterY) / 2 - 8,
        size: 9, width: 48);
    label('BACK OF BOX', 110, baseY + 30, size: 10, width: 110);
    return pw.SizedBox(
        width: plotWidth, height: height, child: pw.Stack(children: children));
  }

  pw.Widget header(String title) =>
      pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text('PIPE & WIRE  /  $title',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 5),
        pw.Text(
            'Width ${boxPrintInches(width)}  |  ${autoDepth ? 'AUTO preview depth' : 'Depth'} ${boxPrintInches(depth)}  |  ${rows.length} row(s)'),
        pw.SizedBox(height: 10),
      ]);
  pw.Widget footer(int page) =>
      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Text(
            'Not to scale - use shown dimensions. All measurements in inches.',
            style: const pw.TextStyle(fontSize: 9)),
        pw.Text('Page $page', style: const pw.TextStyle(fontSize: 9)),
      ]);
  var page = 0;
  for (final r in rows) {
    // Up to eight centers per drawing; closer marks get fewer per sheet.
    var chunk = 8;
    final baseScale = math.min(600 / (right - left),
        240 / math.max(depth, r.face + r.ods.reduce(math.max) + .25));
    for (var i = 1; i < r.centers.length; i++) {
      if ((r.centers[i] - r.centers[i - 1]).abs() * baseScale < 46)
        chunk = math.min(chunk, 4);
      if ((r.centers[i] - r.centers[i - 1]).abs() * baseScale < 15) chunk = 1;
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
                    header('BOX LAYOUT / ROW ${r.id} / ${r.type}'),
                    pw.Text(
                        'Top marks: from LEFT BOX EDGE to center. Lower marks: from BACK OF BOX to center.',
                        style: const pw.TextStyle(fontSize: 11)),
                    pw.Text(
                        '${_printText(r.support)}${begin > 0 || end < r.sizes.length ? ' (enlarged section)' : ''}',
                        style: const pw.TextStyle(fontSize: 10)),
                    pw.Text(exampleText,
                        style: const pw.TextStyle(fontSize: 10)),
                    pw.SizedBox(height: 8),
                    drawing(r, begin, end),
                    if (warning != null)
                      pw.Text(_printText(warning),
                          style: const pw.TextStyle(fontSize: 10)),
                    pw.Spacer(),
                    footer(currentPage),
                  ])));
    }
  }
  return doc.save();
}

class BoxLayoutPrintPreview extends StatelessWidget {
  const BoxLayoutPrintPreview({super.key, required this.bytes});
  final Uint8List bytes;
  @override
  Widget build(BuildContext context) => PwPdfPreview(bytes: bytes,
    filename: 'pipe-and-wire-box-layout.pdf', pageFormat: PdfPageFormat.letter.landscape,
    closeKey: const ValueKey('box-print-close'), doneKey: const ValueKey('box-print-done'));
}
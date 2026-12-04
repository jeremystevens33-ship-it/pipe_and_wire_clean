import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'box_layout_distribution.dart';

Future<BoxDistribution?> showBoxDistributionDialog(
    BuildContext context,
    List<double> centers,
    List<double> diameters,
    int endpointA,
    int endpointB,
    String Function(double) format) {
  var equalCenters = false;
  return showDialog<BoxDistribution>(
      context: context,
      builder: (dialogContext) => RotatedBox(
            quarterTurns: 1,
            child: StatefulBuilder(builder: (context, refresh) {
              final preview = distributeBoxConduits(
                  centers, diameters, endpointA, endpointB,
                  equalCenters: equalCenters);
              final middleCount = math.max(0, preview.indices.length - 2);
              return AlertDialog(
                backgroundColor: const Color(0xFF19191D),
                insetPadding: const EdgeInsets.all(12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side:
                        const BorderSide(color: Color(0xFF9E9E9E), width: 1.4)),
                scrollable: true,
                title: const Text('Distribute Between',
                    style: TextStyle(color: Colors.white, fontSize: 21)),
                content: SizedBox(
                    width: 560,
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                              'P${preview.indices.first + 1} and P${preview.indices.last + 1} stay fixed. '
                              '${middleCount == 1 ? 'Only the conduit between them moves.' : 'Only the $middleCount conduits between them move.'}',
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 14)),
                          const SizedBox(height: 10),
                          Row(children: [
                            for (final centersMode in [false, true]) ...[
                              if (centersMode) const SizedBox(width: 8),
                              Expanded(
                                  child: OutlinedButton(
                                key: ValueKey(centersMode
                                    ? 'box-distribute-centers'
                                    : 'box-distribute-gaps'),
                                onPressed: () =>
                                    refresh(() => equalCenters = centersMode),
                                style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    backgroundColor: equalCenters == centersMode
                                        ? const Color(0xFF9E2424)
                                        : const Color(0xFF2C3030),
                                    minimumSize: const Size.fromHeight(44),
                                    side: BorderSide(
                                        color: equalCenters == centersMode
                                            ? Colors.redAccent
                                            : Colors.white54),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(6))),
                                child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(centersMode
                                        ? 'Equal center-to-center'
                                        : 'Equal clear gaps')),
                              )),
                            ]
                          ]),
                          SizedBox(
                              height: 108,
                              child: CustomPaint(
                                  key: const ValueKey('box-distribute-preview'),
                                  painter: BoxDistributionPreviewPainter(
                                      preview, diameters, format))),
                          Text(
                              preview.error ??
                                  (equalCenters
                                      ? 'Center spacing: ${format(preview.centerSpacing!)}″'
                                      : 'Clear gap: ${format(preview.clearGap)}″'),
                              key: const ValueKey('box-distribute-readout'),
                              style: TextStyle(
                                  color: preview.canApply
                                      ? Colors.greenAccent
                                      : Colors.amber,
                                  fontSize: 15)),
                        ])),
                actions: [
                  TextButton(
                      key: const ValueKey('box-distribute-cancel'),
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Cancel',
                          style: TextStyle(color: Colors.white70))),
                  FilledButton(
                      key: const ValueKey('box-distribute-apply'),
                      onPressed: preview.canApply
                          ? () => Navigator.pop(dialogContext, preview)
                          : null,
                      style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF9E2424),
                          foregroundColor: Colors.white),
                      child: const Text('Apply')),
                ],
              );
            }),
          ));
}

class BoxDistributionPreviewPainter extends CustomPainter {
  BoxDistributionPreviewPainter(this.preview, this.diameters, this.format);
  final BoxDistribution preview;
  final List<double> diameters;
  final String Function(double) format;

  @override
  void paint(Canvas canvas, Size size) {
    final first = preview.indices.first, last = preview.indices.last;
    final left = preview.centers[first] - diameters[first] / 2;
    final right = preview.centers[last] + diameters[last] / 2;
    final maxOD = preview.indices.map((i) => diameters[i]).reduce(math.max);
    final scale = math.min((size.width - 32) / math.max(.01, right - left),
        (size.height - 40) / maxOD);
    final origin = (size.width - (right - left) * scale) / 2;
    final y = size.height / 2 - 4;
    canvas.drawLine(Offset(origin, y), Offset(size.width - origin, y),
        Paint()..color = Colors.white24);
    void text(String label, Offset center, Color color) {
      final painter = TextPainter(
          text: TextSpan(
              text: label, style: TextStyle(color: color, fontSize: 12)),
          textDirection: TextDirection.ltr)
        ..layout();
      painter.paint(
          canvas, center - Offset(painter.width / 2, painter.height / 2));
    }

    for (final i in preview.indices) {
      final x = origin + (preview.centers[i] - left) * scale;
      final fixed = i == first || i == last;
      final color = !preview.canApply
          ? Colors.amber
          : fixed
              ? Colors.white
              : Colors.greenAccent;
      canvas.drawCircle(Offset(x, y), diameters[i] * scale / 2,
          Paint()..color = const Color(0xFF111216));
      canvas.drawCircle(
          Offset(x, y),
          diameters[i] * scale / 2,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = fixed ? 2 : 1.5);
      text('P${i + 1}', Offset(x, y), color);
      text('${format(preview.centers[i])}″', Offset(x, size.height - 10),
          Colors.white70);
    }
  }

  @override
  bool shouldRepaint(covariant BoxDistributionPreviewPainter oldDelegate) =>
      true;
}

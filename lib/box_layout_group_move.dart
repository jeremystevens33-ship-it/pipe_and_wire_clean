import 'dart:math' as math;

/// Center the row's outside-edge envelope, preserving all relative positions.
/// Do not round individual centers: mixed diameters can require 1/32 offsets.
List<double> centerBoxConduits(
    List<double> centers, List<double> diameters, double boxWidth) {
  if (centers.isEmpty) return [];
  final left =
      List.generate(centers.length, (i) => centers[i] - diameters[i] / 2)
          .reduce(math.min);
  final right =
      List.generate(centers.length, (i) => centers[i] + diameters[i] / 2)
          .reduce(math.max);
  final shift = boxWidth / 2 - (left + right) / 2;
  return [for (final center in centers) center + shift];
}

/// A box width entered in sixteenths can have a midpoint in thirty-seconds.
String formatBoxRulerValue(double value) {
  final units = (value * 32).round();
  final whole = units ~/ 32, remainder = units % 32;
  if (remainder == 0) return '$whole';
  final divisor = remainder.gcd(32);
  final fraction = '${remainder ~/ divisor}/${32 ~/ divisor}';
  return whole == 0 ? fraction : '$whole $fraction';
}

/// Move one row's selected conduits with one shared delta. Snap the anchor,
/// preserving exact spacing inside the group, including mixed pipe diameters.
List<double> translateBoxConduits(
    List<double> centers, Set<int> selected, int anchor, double deltaInches) {
  if (!deltaInches.isFinite ||
      !selected.contains(anchor) ||
      selected.any((i) => i < 0 || i >= centers.length)) {
    throw ArgumentError('Choose valid conduits and a finite movement.');
  }
  final delta = deltaInches.abs() < 1e-9
      ? 0.0
      : ((centers[anchor] + deltaInches) * 16).round() / 16 - centers[anchor];
  return [
    for (var i = 0; i < centers.length; i++)
      centers[i] + (selected.contains(i) ? delta : 0)
  ];
}

/// Stable physical order, so equal positions do not swap conduit identities.
List<int> boxConduitOrder(List<double> centers) =>
    List.generate(centers.length, (i) => i)
      ..sort((a, b) {
        final compared = centers[a].compareTo(centers[b]);
        return compared == 0 ? a.compareTo(b) : compared;
      });

/// Sparse imperial ruler labels; finer markings appear as the view is enlarged.
double boxRulerInterval(double pixelsPerInch) {
  if (!pixelsPerInch.isFinite || pixelsPerInch <= 0) {
    throw ArgumentError.value(pixelsPerInch, 'pixelsPerInch');
  }
  const steps = [
    .125,
    .25,
    .5,
    1.0,
    2.0,
    4.0,
    6.0,
    12.0,
    24.0,
    48.0,
    96.0,
    192.0
  ];
  for (final step in steps) {
    if (step * pixelsPerInch >= 64) return step;
  }
  return 192 *
      math
          .pow(2, (math.log(64 / (192 * pixelsPerInch)) / math.ln2).ceil())
          .toDouble();
}

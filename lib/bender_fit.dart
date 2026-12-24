import 'dart:math' as math;
import 'bender_catalog.dart';

/// Manufacturer limits and geometric checks are deliberately separate.
/// No finding is a certification that a complete bend sequence fits a machine.
class BenderFitFinding {
  const BenderFitFinding(this.code, this.message, {this.limit, this.available});
  final String code;
  final String message;
  final double? limit;
  final double? available;
}

bool hasVerified555Limits(Bender bender) =>
    const {greenlee555ClassicBrand, greenlee555CxDxSingleBrand,
      greenlee555CxDxComboBrand}.contains(bender.brand) &&
    const {'0.5', '0.75', '1.0', '1.25', '1.5', '2.0'}
        .contains(bender.conduitSize) &&
    const {ConduitType.emt, ConduitType.rigid}.contains(bender.conduitType);

// Greenlee 99936372 / IM1448 Rev14 (04/25), pp.15–16 (Classic);
// 52065584 Rev3 (01/19), pp.11–12 (Single); 52055799 Rev3 (08/13),
// pp.17–18 (Combo). Stub and Offset Table dimensions are inches.
double? minimum555Stub(Bender bender) =>
    hasVerified555Limits(bender) ? bender.deduct + 2 : null;

HydraulicShoeSetup? _verified881Shoe(Bender bender) {
  if (bender.conduitType != ConduitType.emt && bender.conduitType != ConduitType.rigid) return null;
  final shoe = hydraulicShoeSetup(bender.brand, bender.conduitSize);
  return shoe?.calculationsSupported == true ? shoe : null;
}

double? minimumBenderStub(Bender bender) =>
    _verified881Shoe(bender)?.minimumStub(bender.conduitType) ?? minimum555Stub(bender);

double? minimumBenderMarkFromEnd(Bender bender) =>
    _verified881Shoe(bender)?.minimumMark(bender.conduitType) ??
    (hasVerified555Limits(bender) ? 2 : null);

// Greenlee IM981 Rev20 pp.28–31: explicit MINIMUM H rows, inches.
// These are offset heights from the Special Bending Information Chart, not
// shoe CLR, mark spacings, kick separations or an end-grip specification.
// Chart finished-curve radii remain separate from nominal shoe CLR.
double? minimumBenderOffsetHeight(Bender bender, double angle) {
  if (bender.brand == 'Greenlee 1818') {
    return _minimum1818Height(bender, angle);
  }
  if (_verified881Shoe(bender) == null) return minimum555OffsetHeight(bender, angle);
  const angles = [15.0, 22.5, 30.0, 45.0, 60.0];
  final index = angles.indexOf(angle);
  if (index < 0) return null;
  const emt = {
    '2.5': [2.54, 4.47, 6.80, 12.49, 19.23],
    '3.0': [2.62, 4.72, 7.30, 13.73, 21.48],
    '3.5': [3.00, 5.43, 8.42, 15.87, 24.86],
    '4.0': [3.67, 6.53, 10.01, 18.60, 28.86],
  };
  const rigid = {
    '2.5': [2.54, 4.47, 6.80, 12.49, 19.23],
    '3.0': [2.68, 4.81, 7.42, 13.90, 21.68],
    '3.5': [3.12, 5.60, 8.64, 16.19, 25.24],
    // The manual actually prints 10.13591. Do not round the check down.
    '4.0': [3.73, 6.62, 10.13591, 18.78, 29.08],
  };
  return (bender.conduitType == ConduitType.emt ? emt : rigid)[bender.conduitSize]?[index];
}

// Greenlee 99901404 / IM1101 Rev18 (05/21), pp.12–17. These are the
// printed minimum H values for the special bending chart, not hook spacing.
double? _minimum1818Height(Bender bender, double angle) {
  final index = const [15.0, 22.5, 30.0, 45.0, 60.0].indexOf(angle);
  if (index < 0) return null;
  const emt = {
    '0.75': [1.13, 1.94, 2.90, 5.18, 7.83],
    '1.0': [1.24, 2.18, 3.30, 6.04, 9.26],
    '1.25': [1.45, 2.58, 3.96, 7.36, 11.42],
    '1.5': [1.50, 2.65, 4.06, 7.50, 11.60],
    '2.0': [1.80, 3.14, 4.75, 8.68, 13.31],
  };
  const rigid = {
    // The 15° row prints an anomalous 9.22; leave it unverified.
    '0.5': [null, 1.50, 2.15, 3.61, 5.20],
    '0.75': [1.06, 1.81, 2.70, 4.80, 7.22],
    '1.0': [1.33, 2.28, 3.39, 6.05, 9.12],
    '1.25': [1.54, 2.67, 4.01, 7.25, 11.02],
    '1.5': [1.87, 3.20, 4.87, 8.81, 13.41],
    // The 1818 manual restricts the 2-inch rigid stub setup to aluminum;
    // our RMC selector does not distinguish steel from aluminum.
  };
  return switch (bender.conduitType) {
    ConduitType.emt => emt[bender.conduitSize]?[index],
    ConduitType.rigid => rigid[bender.conduitSize]?[index],
    _ => null,
  };
}

/// These special charts use the outside bend angle for a three-point saddle.
/// The basic 555 offset capacity table does not specify saddle limits.
double? minimumBenderSaddleHeight(Bender bender, double outsideAngle) {
  if (bender.brand == 'Greenlee 1818') {
    return _minimum1818Height(bender, outsideAngle);
  }
  if (_verified881Shoe(bender) != null) {
    return minimumBenderOffsetHeight(bender, outsideAngle);
  }
  return null;
}

List<BenderFitFinding> _stubFindings(Bender bender, double stub) {
  final findings = <BenderFitFinding>[];
  final minimum = minimumBenderStub(bender);
  final shoe = _verified881Shoe(bender);
  if (minimum == null) {
    findings.add(const BenderFitFinding('stubUnknown',
        'Minimum stub is not verified for this bender setup. Check bender fit.'));
  } else if (stub < minimum - 1e-8) {
    findings.add(BenderFitFinding('stubMinimum',
      'Selected measuring end: stub ${_inches(stub)}; minimum ${_inches(minimum)}'
      '${shoe == null ? ' (take-up + 2")' : ' (Greenlee Table 2)'}.',
      limit: minimum, available: stub));
  }
  if (shoe != null) {
    final mark = stub - bender.deduct;
    final minMark = shoe.minimumMark(bender.conduitType);
    if (mark < minMark - 1e-8) {
      findings.add(BenderFitFinding('saddleMarkMinimum',
        'Saddle mark ${_inches(mark)} from the end; minimum ${_inches(minMark)}.',
        available: mark, limit: minMark));
    }
    findings.add(BenderFitFinding('shoeSetup',
      '881CT one-shot shoe group ${shoe.group}: align the 90° mark with the outside edge of the saddle. '
      'Use the matching one-shot follow bar.'));
  }
  return findings;
}

/// Minimum OFFSET HEIGHT, not a mark-to-mark spacing or generic kick limit.
/// Only angles with explicit capacity rows are supported; no interpolation.
double? minimum555OffsetHeight(Bender bender, double angle) {
  if (!hasVerified555Limits(bender)) return null;
  final index = const ['0.5', '0.75', '1.0', '1.25', '1.5', '2.0']
      .indexOf(bender.conduitSize);
  final heights = switch (angle) {
    15 => const [2.0, 2.0, 4.0, 4.0, 4.0, 6.0],
    30 => const [4.0, 4.0, 6.0, 8.0, 8.0, 10.0],
    45 => const [6.0, 8.0, 8.0, 10.0, 12.0, 14.0],
    _ => null,
  };
  return heights?[index];
}

String _inches(double value) {
  final ticks = (value.abs() * 16).round();
  final whole = ticks ~/ 16;
  var numerator = ticks % 16;
  var denominator = 16;
  while (numerator > 0 && numerator.isEven) {
    numerator ~/= 2;
    denominator ~/= 2;
  }
  final fraction = numerator == 0 ? '' : '$numerator/$denominator';
  final number = whole > 0 ? '$whole${fraction.isEmpty ? '' : ' $fraction'}'
      : fraction.isEmpty ? '0' : fraction;
  return '${value < 0 && ticks > 0 ? '-' : ''}$number"';
}

// Show a minimum as the next usable sixteenth, never below its chart value.
String _minimumInches(double value) => _inches((value * 16 - 1e-8).ceil() / 16);

/// Developed curve spacing is independent of the operator's mark reference.
/// A negative straight gap means nominal bend arcs intersect on the same pipe.
List<BenderFitFinding> checkAdjacentBendClearance({required Bender bender,
  required List<double> centers, required List<double> angles}) {
  if (centers.length < 2 || centers.length != angles.length ||
      ![bender.clr, ...centers, ...angles].every((v) => v.isFinite) ||
      bender.clr <= 0 || angles.any((a) => a <= 0 || a > 180)) {
    return [];
  }
  double? shortestGap;
  double? shortestSpacing;
  double? requiredSpacing;
  for (var i = 1; i < centers.length; i++) {
    final spacing = (centers[i] - centers[i - 1]).abs();
    final minimum = math.pi * bender.clr * (angles[i] + angles[i - 1]) / 360;
    final gap = spacing - minimum;
    if (shortestGap == null || gap < shortestGap) {
      shortestGap = gap;
      shortestSpacing = spacing;
      requiredSpacing = minimum;
    }
  }
  if (shortestGap! >= -1e-8) return [];
  return [BenderFitFinding('curveOverlap',
    'Bends are too close for the selected radius. '
    'Center spacing ${_inches(shortestSpacing!)}; nominal curves need '
    '${_minimumInches(requiredSpacing!)} before allowing for shoe clearance. '
    'Try a shallower angle or increase spacing.',
    limit: requiredSpacing, available: shortestSpacing)];
}

List<BenderFitFinding> check90BenderFit({required Bender bender,
  required double stub, required double otherLeg, required double pipeOD,
  double? pieceLength}) {
  if (![stub, otherLeg, pipeOD, bender.clr, bender.deduct].every((v) => v.isFinite)) {
    return [const BenderFitFinding('invalid', 'Bender fit cannot be checked: invalid dimensions.')];
  }
  final findings = _stubFindings(bender, stub);
  final envelope = bender.clr + pipeOD / 2;
  if (bender.clr <= 0 || pipeOD <= 0) {
    findings.add(const BenderFitFinding('geometryUnknown', 'Bend radius/diameter is missing; check bend fit.'));
  } else if (math.min(stub, otherLeg) < envelope - 1e-8) {
    findings.add(BenderFitFinding('curveRoom',
        'Bend geometry needs at least ${_inches(envelope)} on each side of the 90.',
        limit: envelope, available: math.min(stub, otherLeg)));
  }
  if (pieceLength != null) {
    final center = stub - envelope + math.pi * bender.clr / 4;
    findings.addAll(checkBendPiece(bender: bender, centers: [center],
      angles: const [90], pieceLength: pieceLength));
  }
  return findings;
}

/// Nominal curve bounds on one unbroken piece, measured from the same end.
/// Extensions across couplings cannot supply room for a bend or its grip.
/// This does not change layout geometry or establish machine grip clearance.
List<BenderFitFinding> checkBendPiece({required Bender bender,
  required List<double> centers, required List<double> angles,
  required double pieceLength,
  bool describeCurveOverrun = false,
  String overlengthGuidance =
      'Plan separate pieces and keep every bend clear of the couplings.'}) {
  if (centers.isEmpty || centers.length != angles.length ||
      ![pieceLength, bender.clr, ...centers, ...angles].every((v) => v.isFinite) ||
      pieceLength <= 0 || bender.clr <= 0 || angles.any((a) => a <= 0 || a > 180)) {
    return [const BenderFitFinding('invalid', 'Piece fit cannot be checked: invalid dimensions.')];
  }
  final findings = <BenderFitFinding>[];
  final available = math.min(pieceLength, 120.0);
  if (pieceLength > 120 + 1e-8) {
    findings.add(BenderFitFinding('pieceLength',
      'Bent piece requires ${_inches(pieceLength)}. A 10-foot stick provides 120". '
      '$overlengthGuidance',
      limit: 120, available: pieceLength));
  }
  var first = double.infinity;
  var last = double.negativeInfinity;
  for (var i = 0; i < centers.length; i++) {
    final halfArc = math.pi * bender.clr * angles[i] / 360;
    first = math.min(first, centers[i] - halfArc);
    last = math.max(last, centers[i] + halfArc);
  }
  if (first < -1e-8 || last > available + 1e-8) {
    final ends = [
      if (first < -1e-8) 'starts ${_inches(-first)} before the measuring end',
      if (last > available + 1e-8)
        'ends ${_inches(last - available)} past the far end',
    ].join(' and ');
    findings.add(BenderFitFinding('curveOutsidePiece',
      describeCurveOverrun
          ? 'The bend layout $ends on this ${_inches(available)} piece. '
              'Review the bend angle, center distance, or finished run length.'
          : 'A bend curve extends beyond this piece. '
              'Extra pipe across a coupling does not count as bending room.'));
  }
  findings.add(BenderFitFinding('endGripUnknown',
    'Straight pipe before/after the bend curves: ${_inches(math.max(0, first))} / '
    '${_inches(math.max(0, available - last))}. '
    'Minimum end grip and bend-order clearance are not verified for this setup; check shoe/roller fit.',
    available: math.min(first, available - last)));
  return findings;
}

List<BenderFitFinding> checkOffsetBenderFit({required Bender bender,
  required double height, required double angle,
  List<double>? centers, double? pieceLength, String? overlengthGuidance,
  bool describeCurveOverrun = false}) {
  if (!height.isFinite || !angle.isFinite || height <= 0 || angle <= 0 || angle >= 90) {
    return [const BenderFitFinding('invalid', 'Offset fit cannot be checked: invalid height or angle.')];
  }
  final minimum = minimumBenderOffsetHeight(bender, angle);
  final findings = <BenderFitFinding>[];
  if (minimum == null) {
    findings.add(const BenderFitFinding('offsetUnknown',
        'Minimum offset is not verified for this bender/angle. Check shoe and roller clearance between bends.'));
  } else if (height < minimum - 1e-8) {
    final method = hasVerified555Limits(bender)
        ? ' (basic offset table). Tighter offsets may require the additional bending chart.'
        : ' (special bending chart).';
    findings.add(BenderFitFinding('offsetMinimum',
      '${_inches(height)} offset at $angle°; manufacturer minimum '
      '${_minimumInches(minimum)} for this conduit size$method Try a shallower angle.',
      limit: minimum, available: height));
  }
  final bendCenters = centers ?? [0.0, height / math.sin(angle * math.pi / 180)];
  findings.addAll(checkAdjacentBendClearance(bender: bender, centers: bendCenters,
    angles: List.filled(bendCenters.length, angle)));
  // IDEAL's hand-bender offset instructions recommend shallow angles for
  // 1–2 inch box offsets. This is a clearance advisory, not a rated minimum.
  if (const {'Ideal', 'Ideal (Iron)'}.contains(bender.brand) &&
      height >= 1 && height <= 2 && angle >= 30 && findings.every((f) => f.code != 'curveOverlap')) {
    findings.add(const BenderFitFinding('smallOffsetGuidance',
      'Small offset with a steep angle. IDEAL recommends 10° for 1–2" box offsets. '
      'A shallower angle gives the bender more room. Check shoe clearance.'));
  }
  if (centers != null && pieceLength != null) {
    findings.addAll(checkBendPiece(bender: bender, centers: centers,
      angles: List.filled(centers.length, angle), pieceLength: pieceLength,
      describeCurveOverrun: describeCurveOverrun,
      overlengthGuidance: overlengthGuidance ??
          'Plan separate pieces and keep every bend clear of the couplings.'));
  }
  return findings;
}

List<BenderFitFinding> checkThreePointSaddleFit({required Bender bender,
  required double height, required double outsideAngle,
  required List<double> centers, required double pieceLength,
  bool describeCurveOverrun = false, String? overlengthGuidance}) {
  final angles = [outsideAngle, outsideAngle * 2, outsideAngle];
  final minimum = minimumBenderSaddleHeight(bender, outsideAngle);
  return [
    if (minimum != null && height < minimum - 1e-8)
      BenderFitFinding('saddleMinimum',
        '${_inches(height)} saddle at ${outsideAngle * 2}° center; manufacturer chart '
        'minimum ${_minimumInches(minimum)}. Try a shallower angle.',
        limit: minimum, available: height),
    ...checkAdjacentBendClearance(bender: bender, centers: centers, angles: angles),
    ...checkBendPiece(bender: bender, centers: centers, angles: angles,
      pieceLength: pieceLength, describeCurveOverrun: describeCurveOverrun,
      overlengthGuidance: overlengthGuidance ??
          'Plan separate pieces and keep every bend clear of the couplings.'),
  ];
}

/// [center] is the developed center-of-bend mark, independent of hook/notch.
/// [pieceLength] ends at the cut/coupling, never at the far end of an extension.
List<BenderFitFinding> checkKickBenderFit({required Bender bender,
  required double stub, required double pipeOD, required double angle,
  required double center, required double pieceLength}) {
  if (![stub, pipeOD, angle, center, pieceLength, bender.clr].every((v) => v.isFinite) ||
      angle <= 0 || angle >= 90 || bender.clr <= 0 || pipeOD <= 0 || pieceLength <= 0) {
    return [const BenderFitFinding('invalid', 'Kick fit cannot be checked: invalid dimensions.')];
  }
  final findings = _stubFindings(bender, stub);
  final halfArc = math.pi * bender.clr * angle / 360;
  final curve90End = stub - bender.clr - pipeOD / 2 + math.pi * bender.clr / 2;
  final gap = center - halfArc - curve90End;
  final tail = math.min(pieceLength, 120.0) - center - halfArc;
  findings.addAll(checkBendPiece(bender: bender, centers: [center],
    angles: [angle], pieceLength: pieceLength).where((v) => v.code == 'pieceLength'));
  if (gap < -1e-8) {
    findings.add(BenderFitFinding('curveOverlap',
      'Kick curve overlaps the 90 by ${_inches(-gap)}; increase bend separation.', available: gap));
  }
  if (center - halfArc < -1e-8 || tail < -1e-8) {
    findings.add(BenderFitFinding('curveOutsidePiece',
        'Kick curve extends beyond this piece. Extra pipe across a coupling does not count as bending room.', available: tail));
  }
  findings.add(BenderFitFinding('kickGripUnknown',
      'After the kick curve: ${_inches(math.max(0, tail))} straight on this piece. '
      'Minimum end grip and bend-order clearance are not verified; check shoe/roller fit before bending.', available: tail));
  // A planning caution, not a manufacturer grip minimum. Only surface it
  // when less than one foot of this actual piece remains beyond the curve.
  if (tail >= 0 && tail < 12 - 1e-8) {
    findings.add(BenderFitFinding('shortKickTail',
      'Only ${_inches(tail)} of straight pipe remains after the kick curve. '
      'Increase leg length and shorten the adjoining straight piece to suit, or try a steeper kick angle. '
      'Recheck shoe/roller grip before bending.',
      available: tail));
  }
  return findings;
}

List<BenderFitFinding> checkBackToBackBenderFit({required Bender bender,
  required double stub1, required double stub2, required double distance,
  required double pipeOD}) {
  final findings = <BenderFitFinding>[];
  for (final entry in [(1, stub1), (2, stub2)]) {
    for (final finding in check90BenderFit(bender: bender, stub: entry.$2,
        otherLeg: distance, pipeOD: pipeOD)) {
      findings.add(BenderFitFinding(finding.code,
        'Bend ${entry.$1}: ${finding.message}',
        limit: finding.limit, available: finding.available));
    }
  }
  final envelope = 2 * bender.clr + pipeOD;
  if (bender.clr > 0 && pipeOD > 0 && distance < envelope - 1e-8) {
    findings.add(BenderFitFinding('curveOverlap',
      'Back-to-back distance ${_inches(distance)} is below the '
      '${_inches(envelope)} needed for two nominal 90° curves.',
      available: distance, limit: envelope));
  }
  final cut = stub1 + distance + stub2 - 2 * bender.gain;
  final center1 = stub1 - bender.clr - pipeOD / 2 + math.pi * bender.clr / 4;
  final center2 = cut - (stub2 - bender.clr - pipeOD / 2 + math.pi * bender.clr / 4);
  findings.addAll(checkBendPiece(bender: bender, centers: [center1, center2],
    angles: const [90, 90], pieceLength: cut,
    overlengthGuidance: 'If a dimension can change, edit it in Measurements '
        'and recalculate. If the dimensions are fixed, plan the cuts so a '
        'separate straight piece extends one stub and the coupling stays '
        'clear of the bend.'));
  findings.add(const BenderFitFinding('sequenceUnknown',
    'Shoe/roller clearance for the second bend and chosen feed method is not verified. Check bender fit; reversing is not an automatic solution.'));
  return findings;
}

String? benderFitText(Iterable<BenderFitFinding> findings) {
  // Setup instructions and unknown limits are reference notes, not evidence
  // that an otherwise ordinary layout has a fit problem.
  const referenceOnly = {'stubUnknown', 'offsetUnknown', 'endGripUnknown',
    'kickGripUnknown', 'sequenceUnknown', 'shoeSetup', 'saddleUnknown'};
  final messages = findings.where((finding) => !referenceOnly.contains(finding.code))
      .map((finding) => finding.message).toSet().toList();
  return messages.isEmpty ? null : messages.join('\n');
}

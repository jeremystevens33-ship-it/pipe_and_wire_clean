import 'dart:math' as math;
import 'bending_data.dart' as b;
import 'bender_fit.dart' as fit;

class KickAngleOption {
  final double angle, markA, markB, cutLength, curveGap, straightAfterKick;
  final List<fit.BenderFitFinding> findings;
  const KickAngleOption(
      {required this.angle,
      required this.markA,
      required this.markB,
      required this.cutLength,
      required this.curveGap,
      required this.straightAfterKick,
      required this.findings});

  // Unknown manufacturer limits remain cautions, never proof of physical fit.
  static const _blocking = {
    'invalid',
    'geometryUnknown',
    'curveRoom',
    'stubMinimum',
    'saddleMarkMinimum',
    'curveOverlap',
    'curveOutsidePiece',
    'pieceLength',
    'shortKickTail'
  };
  bool get enabled =>
      [markA, markB, cutLength, curveGap, straightAfterKick]
          .every((v) => v.isFinite) &&
      markA >= 0 &&
      markB >= 0 &&
      !findings.any((f) => _blocking.contains(f.code));
  String? get reason {
    for (final finding in findings) {
      if (_blocking.contains(finding.code)) return finding.message;
    }
    return enabled ? null : 'The bend marks do not fit this layout.';
  }

  String? get clearanceAdvisory => findings
      .where((f) => f.code == 'kickClearanceAdvisory')
      .firstOrNull
      ?.message;
}

/// Preview only: uses the same mark references, stock limits and fit checks as
/// the result screen. No controller, saved layout or bender data is modified.
List<KickAngleOption> kickAngleOptions(
        {required b.Bender bender,
        required double stub,
        required double kickHeight,
        required double leg,
        required double pipeOD,
        required double gain90,
        required b.BendingMethod method,
        double startAllowance = 0,
        double endAllowance = 0}) =>
    [
      for (final angle in const [10.0, 15.0, 22.5, 30.0, 45.0, 60.0])
        evaluateKickAngle(
            bender: bender,
            stub: stub,
            kickHeight: kickHeight,
            leg: leg,
            od: pipeOD,
            gain: gain90,
            method: method,
            angle: angle,
            startAllowance: startAllowance,
            endAllowance: endAllowance),
    ];

KickAngleOption evaluateKickAngle({
  required b.Bender bender,
  required double stub,
  required double kickHeight,
  required double leg,
  required double od,
  required double gain,
  required b.BendingMethod method,
  required double angle,
  double startAllowance = 0,
  double endAllowance = 0,
}) {
  final invalid = ![
        stub,
        kickHeight,
        leg,
        od,
        gain,
        bender.clr,
        bender.deduct,
        angle
      ].every((v) => v.isFinite) ||
      stub <= 0 ||
      kickHeight <= 0 ||
      angle <= 0 ||
      angle >= 90 ||
      leg <= 0 ||
      od <= 0 ||
      bender.clr <= 0;
  if (invalid) {
    return KickAngleOption(
        angle: angle,
        markA: 0,
        markB: 0,
        cutLength: 0,
        curveGap: 0,
        straightAfterKick: 0,
        findings: const [
          fit.BenderFitFinding('invalid', 'Check the layout dimensions first.')
        ]);
  }
  double mark(b.BendingMethod reference) => b.calculateKick90MarkB(
      stub: stub,
      kickHeight: kickHeight,
      angleDeg: angle,
      gain90: gain,
      pipeOD: od,
      clr: bender.clr,
      deduct: bender.deduct,
      method: reference);
  final center = mark(b.BendingMethod.centerline) + startAllowance;
  final cut = b.calculateKick90CutLength(
          stub: stub,
          leg: leg,
          kickHeight: kickHeight,
          angleDeg: angle,
          gain90: gain) +
      startAllowance +
      endAllowance;
  final halfArc = math.pi * bender.clr * angle / 360;
  return KickAngleOption(
      angle: angle,
      markA: b.calculateKick90MarkA(stub: stub, takeUp: bender.deduct) +
          startAllowance,
      markB: mark(method) + startAllowance,
      cutLength: cut,
      curveGap: center -
          halfArc -
          b.calculateCurveEnd(
              stub: stub + startAllowance, clr: bender.clr, pipeOD: od),
      straightAfterKick: math.min(cut, 120) - center - halfArc,
      findings: [
        ...fit.check90BenderFit(
            bender: bender,
            stub: stub + startAllowance,
            otherLeg: leg,
            pipeOD: od),
        ...fit.checkKickBenderFit(
            bender: bender,
            stub: stub + startAllowance,
            pipeOD: od,
            angle: angle,
            center: center,
            pieceLength: cut),
      ]);
}

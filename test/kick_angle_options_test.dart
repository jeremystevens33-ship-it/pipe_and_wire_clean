import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;
import 'package:pipe_and_wire_clean/kick_angle_options.dart';

void main() {
  final ideal = b
      .matchingBenderModels(
          brand: 'Ideal', conduitSize: '0.75', conduitType: b.ConduitType.emt)
      .single;
  final od = b.emtOD['0.75']!;
  final gain = b.calculateGain90(ideal.clr, od);
  List<KickAngleOption> options(
          {double leg = 65,
          double stub = 12,
          b.BendingMethod method = b.BendingMethod.notch}) =>
      kickAngleOptions(
          bender: ideal,
          stub: stub,
          kickHeight: 3,
          leg: leg,
          pipeOD: od,
          gain90: gain,
          method: method);

  test(
      'Ideal example enables only 10, 15 and 22.5 while retaining grip caution',
      () {
    final values = options();
    expect(values.where((o) => o.enabled).map((o) => o.angle), [10, 15, 22.5]);
    expect(
        values.singleWhere((o) => o.angle == 45).reason, contains('overlaps'));
    expect(
        values.singleWhere((o) => o.angle == 30).reason, contains('overlaps'));
    final candidate = values.singleWhere((o) => o.angle == 22.5);
    expect(candidate.curveGap, greaterThan(0));
    expect(candidate.straightAfterKick, greaterThan(12));
    expect(candidate.findings.any((f) => f.code == 'kickGripUnknown'), isTrue);
    expect(candidate.markA, 6);
    expect((candidate.markB * 16).round() / 16, 18 + 3 / 16); // Notch reference.
    expect((candidate.cutLength * 16).round() / 16, 74 + 7 / 16);
  });
  test('selected references change marks but not physical clearance decisions',
      () {
    for (final method in b.BendingMethod.values) {
      final values = options(method: method);
      expect(
          values.where((o) => o.enabled).map((o) => o.angle), [10, 15, 22.5]);
      for (final value in values) {
        expect(
            value.markB,
            b.calculateKick90MarkB(
                stub: 12,
                kickHeight: 3,
                angleDeg: value.angle,
                gain90: gain,
                pipeOD: od,
                clr: ideal.clr,
                deduct: ideal.deduct,
                method: method));
      }
    }
  });
  test('rigid allowances translate preview marks and adjust remaining tail', () {
    final machine = b.matchingBenderModels(brand: 'Greenlee 1818', conduitSize: '1.0', conduitType: b.ConduitType.rigid).single;
    final pipeOD = b.grcOD['1.0']!;
    KickAngleOption preview(double start, double end) => evaluateKickAngle(
      bender: machine, stub: 36, kickHeight: 8, leg: 60, od: pipeOD,
      gain: b.calculateGain90(machine.clr, pipeOD), method: b.BendingMethod.hook,
      angle: 15, startAllowance: start, endAllowance: end);
    final base = preview(0, 0);
    final adjusted = preview(.75, -.375);
    expect(adjusted.markA, closeTo(base.markA + .75, 1e-8));
    expect(adjusted.markB, closeTo(base.markB + .75, 1e-8));
    expect(adjusted.cutLength, closeTo(base.cutLength + .375, 1e-8));
    expect(adjusted.curveGap, closeTo(base.curveGap, 1e-8));
    expect(adjusted.straightAfterKick, closeTo(base.straightAfterKick - .375, 1e-8));
  });
  test(
      'short leg, stock overflow, invalid dimensions and inadequate stub disable choices',
      () {
    for (final values in [
      options(leg: 3),
      options(leg: 200),
      options(stub: 2),
      options(leg: double.nan)
    ]) {
      expect(values.any((o) => o.enabled), isFalse);
      expect(values.every((o) => o.reason != null), isTrue);
    }
  });
  test('known manufacturer stub limit cannot be repaired by changing angle',
      () {
    final machine = b
        .matchingBenderModels(
            brand: b.greenlee555ClassicBrand,
            conduitSize: '2.0',
            conduitType: b.ConduitType.emt)
        .single;
    final values = kickAngleOptions(
        bender: machine,
        stub: 12,
        kickHeight: 3,
        leg: 65,
        pipeOD: b.emtOD['2.0']!,
        gain90: machine.gain,
        method: b.BendingMethod.centerline);
    expect(values.any((o) => o.enabled), isFalse);
    expect(values.every((o) => o.findings.any((f) => f.code == 'stubMinimum')),
        isTrue);
  });
}

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;

// Production regression checks plus independent reverse geometry.
// Greenlee 884/885 manual, pp. 10-11: center mark = stub - CLR - OD/2
// + developed length/2; spacing = developed length / number of shots.
// Independent vector reconstruction below checks the resulting finished shape.
// Treating shots as point hinges does not model shoe contact or springback.
double tape(double value) => (value * 16).round() / 16;

List<double> proposedMarks(int shots, {required bool repeatSpacing}) {
  const clr = 16 + .875 + 1.163 / 2;
  final developed = math.pi * clr / 2;
  final midpoint = 36 - clr - 1.163 / 2 + developed / 2;
  final spacing = developed / shots;
  if (repeatSpacing) {
    return b
        .calculateSegmented90(
            centerlineRadius: clr,
            pipeOD: 1.163,
            stubHeight: 36,
            legLength: 60,
            shots: shots)
        .marks;
  }
  return List.generate(
      shots, (i) => tape(midpoint + (i - (shots - 1) / 2) * spacing));
}

List<double> reconstruct(List<double> marks, double cut, double od) {
  var x = marks.first;
  var y = 0.0;
  for (var i = 1; i < marks.length; i++) {
    final direction = i * math.pi / (2 * marks.length);
    final distance = marks[i] - marks[i - 1];
    x += distance * math.cos(direction);
    y += distance * math.sin(direction);
  }
  y += cut - marks.last;
  return [x + od / 2, y + od / 2];
}

void main() {
  test('segmented references preserve the tape origin when feed reverses', () {
    final bender = b.benderDatabase.firstWhere((entry) =>
        entry.brand == 'Greenlee 1818' &&
        entry.conduitSize == '1.0' &&
        entry.conduitType == b.ConduitType.rigid);
    final marks = b.segmentedReferenceMarks(
      centers: [3.6875, 116.3125, 123.6875, 143.875],
      angleDeg: 6,
      method: b.BendingMethod.hook,
      bender: bender,
      pipeOD: 1.315,
      runLength: 147.5625,
      stickLength: 120,
      reverseEndShots: true,
    );
    expect(marks.map((mark) => mark.piece), [1, 1, 2, 2]);
    expect(marks.map((mark) => mark.reverse), [false, true, false, true]);
    expect(marks[0].mark, closeTo(7.7126, .0001));
    expect(marks[1].mark, closeTo(112.2874, .0001));
    expect(marks[2].mark, closeTo(marks[0].mark, .0001));
    expect(marks[3].mark, closeTo(19.8499, .0001));

    final klein = b.benderDatabase.singleWhere((entry) => entry.model == '51606');
    final legacy = b.benderDatabase.singleWhere((entry) => entry.model == '56206');
    expect(klein.clr, 4.625);
    expect(legacy.clr, 5);
    expect(klein.brand, isNot(legacy.brand));
    expect(
      b.getGroupedBenderBrands(),
      anyElement(equals({'type': 'bender', 'name': klein.brand})),
    );
    expect(b.getFilteredPipeSizes(klein.brand).keys, ['0.5']);
    final notch = b.segmentedReferenceMarks(
      centers: [4, 8],
      angleDeg: 6,
      method: b.BendingMethod.notch,
      bender: klein,
      pipeOD: .706,
      runLength: 9,
    );
    expect(notch[0].mark, closeTo(5.5741, .0001));
    expect(notch[1].outside, isTrue);
  });
  for (final shots in [15, 18, 30]) {
    test(
        '$shots shots: rounded repeat layout, count, angle and reverse geometry',
        () {
      final marks = proposedMarks(shots, repeatSpacing: true);
      final exactMarks = proposedMarks(shots, repeatSpacing: false);
      const clr = 16 + .875 + 1.163 / 2;
      final cut = tape(96 - ((2 - math.pi / 2) * clr + 1.163));
      final spacing = tape(math.pi * clr / 2 / shots);
      final midpoint = 36 - clr - 1.163 / 2 + math.pi * clr / 4;
      expect(marks, hasLength(shots));
      expect(shots * (90 / shots), closeTo(90, 1e-10));
      expect(marks.last - marks.first, closeTo((shots - 1) * spacing, 1e-10));
      expect(marks.every((m) => m * 16 == (m * 16).round()), isTrue);
      expect(marks.first, greaterThan(0));
      expect(cut, greaterThan(marks.last));
      final center = shots.isOdd
          ? marks[shots ~/ 2]
          : (marks[shots ~/ 2 - 1] + marks[shots ~/ 2]) / 2;
      expect(center, closeTo(midpoint, 1 / 32 + 1e-10));
      final result = reconstruct(marks, cut, 1.163);
      final individual = reconstruct(exactMarks, cut, 1.163);
      // Bounds specific to this worked example, not a universal guarantee.
      expect(result[0], closeTo(36, .16));
      expect(result[1], closeTo(60, .16));
      expect(individual[0], closeTo(36, .04));
      expect(individual[1], closeTo(60, .04));
      if (shots == 30) {
        // Preserve evidence that rounding a repeat pitch can exceed 1/8 inch.
        expect(result[1] - 60, greaterThan(1 / 8));
      }
    });
  }

  test('surface conversion and From Length inverse agree for both sides', () {
    for (final inside in [true, false]) {
      final clr = b.segmentedCenterlineRadius(
          measuredRadius: 16,
          pipeOD: 1.163,
          support: .875,
          followsInside: inside);
      final measured = b.segmentedMeasuredRadius(
          centerlineRadius: clr,
          pipeOD: 1.163,
          support: .875,
          followsInside: inside);
      expect(measured, closeTo(16, 1e-10));
      final length = b.segmentedDevelopedLength(clr, 90);
      expect(length / (math.pi / 2), closeTo(clr, 1e-10));
    }
  });
  test('rejects impossible dimensions without inventing optional cut length',
      () {
    final invalid = b.calculateSegmented90(
        centerlineRadius: 48, pipeOD: 1.163, stubHeight: 36, shots: 18);
    expect(invalid.warning, isNotNull);
    expect(invalid.cutLength, isNull);
    final shortLeg = b.calculateSegmented90(
        centerlineRadius: 17.4565,
        pipeOD: 1.163,
        stubHeight: 36,
        legLength: 10,
        shots: 18);
    expect(shortLeg.warning, isNotNull);
    expect(
        () => b.calculateSegmented90(
            centerlineRadius: 1, pipeOD: 1.163, stubHeight: 36, shots: 1000),
        throwsArgumentError);
  });

  test('Greenlee published midpoint example and centered 15-shot geometry', () {
    // Manual uses rounded OD/2 = 1.18 and half-developed length = 36.1.
    expect(60 - 46 - 1.18 + 36.1, closeTo(48.92, 1e-10));
    const clr = 46.0;
    const od = 2.375;
    final developed = math.pi * clr / 2;
    final midpoint = 60 - clr - od / 2 + developed / 2;
    final marks = List.generate(15, (i) => midpoint + (i - 7) * developed / 15);
    final result = reconstruct(marks, marks.last + 30, od);
    expect(result[0], closeTo(60, .05));
    final production = b.calculateSegmented90(
        centerlineRadius: clr, pipeOD: od, stubHeight: 60, shots: 15);
    expect(production.midpoint, closeTo(48.92, .03));
    expect(production.spacing, 4 + 13 / 16);
    expect(production.marks[7], tape(production.midpoint));
  });

  test('arc-only uses half-spacing ends and keeps its coupling advisory', () {
    final arc = b.calculateSegmentedArcOption(
        targetDeg: 5, actualArcAngleDeg: 90, runLength: 72);
    expect(arc['bendMarks'], 18);
    expect(arc['spacing'], 4);
    expect(arc['firstBendFromStart'], 2);
    expect(arc['lastBendFromEnd'], 2);
    expect(arc['sticksRequired'], 1);
    expect(arc['finalStickCut'], 72);
    final coupling = b.calculateSegmentedArcOption(
        targetDeg: 5, actualArcAngleDeg: 90, runLength: 240);
    expect(coupling['sticksRequired'], 2);
    expect(
        () => b.calculateSegmentedArcOption(
            targetDeg: 0, actualArcAngleDeg: 90, runLength: 72),
        throwsArgumentError);
  });

  test('120-degree rigid arc can clear the joint with 21 shots', () {
    final radius = b.segmentedCenterlineRadius(
        measuredRadius: 72, pipeOD: 1.315, support: .875, followsInside: true);
    final length = b.segmentedDevelopedLength(radius, 120);
    expect(radius, closeTo(70.4675, 1e-8));
    expect(length, closeTo(147.586787, 1e-6));
    for (final target in [3.0, 4.0, 5.0, 6.0]) {
      final preset = b.calculateSegmentedArcOption(
          targetDeg: target, actualArcAngleDeg: 120, runLength: length);
      expect(preset['hitsCoupling'], isTrue);
    }
    final alternative = b.findSegmentedArcCouplingAlternative(
        actualArcAngleDeg: 120, runLength: length)!;
    expect(alternative['bendMarks'], 21);
    expect(alternative['actualAnglePerBend'] * 21, closeTo(120, 1e-8));
    expect(alternative['hitsCoupling'], isFalse);
    expect(alternative['sticksRequired'], 2);
    expect(alternative['finalStickCut'], closeTo(27.586787, 1e-6));
  });
}

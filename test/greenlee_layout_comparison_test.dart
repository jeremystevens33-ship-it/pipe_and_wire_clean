// Audit/characterization only. No production mark or shrink formula is replaced
// by this test. A passing test can document an unresolved production mismatch.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;
import 'package:pipe_and_wire_clean/rack_state.dart';

double tape(double value) => (value * 16).round() / 16;

// Independent integration of straight tangents and circular bends on developed
// conduit. Centers are developed arc-midpoint stations from the same cut end.
({double endX, double endY, double shrink, double crestX, double crestY}) trace(
    List<double> centers, List<double> turns, double radius) {
  var x = 0.0, y = 0.0, direction = 0.0, station = 0.0;
  var crestX = 0.0, crestY = 0.0;
  for (var i = 0; i < centers.length; i++) {
    final turn = turns[i];
    final arc = radius * turn.abs();
    final start = centers[i] - arc / 2;
    final straight = start - station;
    expect(straight, greaterThanOrEqualTo(-1e-8));
    x += straight * math.cos(direction);
    y += straight * math.sin(direction);
    if (turn < 0 && direction > 0 && direction + turn <= 0) {
      crestX = x - radius * (math.sin(0) - math.sin(direction));
      crestY = y + radius * (math.cos(0) - math.cos(direction));
    }
    final sign = turn.sign;
    x += radius / sign * (math.sin(direction + turn) - math.sin(direction));
    y -= radius / sign * (math.cos(direction + turn) - math.cos(direction));
    direction += turn;
    station = start + arc;
  }
  expect(direction.abs(), lessThan(1e-10));
  return (endX: x, endY: y, shrink: station - x, crestX: crestX, crestY: crestY);
}

// Smooth-curve geometry derived independently of chart values. The straight
// tangent between bends follows from H = 2 R (1-cos a) + tangent*sin a.
({double spacing, double l2, double z, double shrink}) finite(
    double height, double angle, double radius, double x) {
  final tangent = (height - 2 * radius * (1 - math.cos(angle))) / math.sin(angle);
  final arc = radius * angle;
  final horizontal = 2 * radius * math.sin(angle) + tangent * math.cos(angle);
  return (spacing: tangent + arc, l2: tangent + 2 * arc,
    z: x + horizontal, shrink: 2 * arc + tangent - horizontal);
}

void main() {
  final fixture = jsonDecode(File('test/fixtures/greenlee_layout_worked_cases.json').readAsStringSync()) as Map;
  final rows = <Map<String, dynamic>>[];
  for (final raw in fixture['cases'] as List) {
    final row = raw as Map;
    final angleDeg = ((row['outsideAngle'] ?? fixture['outsideAngle']) as num).toDouble();
    final angle = angleDeg * math.pi / 180;
    final height = ((row['height'] ?? fixture['height']) as num).toDouble();
    final size = row['size'] as String;
    final type = b.ConduitType.values.byName(row['material']);
    final r = (row['chartRadius'] as num).toDouble();
    final x = (row['x'] as num).toDouble();
    final l1 = (row['l1'] as num).toDouble();
    final l2 = (row['l2'] as num).toDouble();
    final z = (row['z'] as num).toDouble();
    final model = b.matchingBenderModels(brand: b.greenlee881CtOneShotBrand,
      conduitSize: size, conduitType: type).single;
    final smooth = finite(height, angle, r, x);

    test('881 $size ${type.name} $angleDeg: circular geometry reproduces chart spacing within printed precision', () {
      expect(smooth.spacing, closeTo(l1, .006));
      expect(smooth.l2, closeTo(l2, .006));
      expect(smooth.z, closeTo(z, .006));
      expect((tape(smooth.spacing) - tape(l1)).abs(), lessThanOrEqualTo(1 / 16));
      expect((tape(smooth.l2) - tape(l2)).abs(), lessThanOrEqualTo(1 / 16));
      expect((tape(smooth.z) - tape(z)).abs(), lessThanOrEqualTo(1 / 16));
    });
    test('881 $size ${type.name} $angleDeg: chart past/toward offsets reconstruct their specified endpoints', () {
      for (final toward in [false, true]) {
        const distance = 100.0;
        final first = distance - (toward ? z : x);
        final centers = [first + x + r * angle / 2,
          first + l1 + x + r * angle / 2];
        final path = trace(centers, [angle, -angle], r);
        expect(path.endY, closeTo(height, .02));
        if (toward) {
          expect(path.endX, closeTo(distance, .02));
        } else {
          expect(centers.first - r * angle / 2, distance);
        }
      }
    });
    test('881 $size ${type.name} $angleDeg: chart three-bend saddle reconstructs height and center', () {
      const centerDistance = 60.0;
      final first = centerDistance - z;
      final centers = [first + x + r * angle / 2,
        first + l1 + x + r * angle,
        first + l1 + l2 + x + r * angle / 2];
      final path = trace(centers, [angle, -2 * angle, angle], r);
      expect(path.crestX, closeTo(centerDistance, .02));
      expect(path.crestY, closeTo(height, .02));
      expect(path.endY, closeTo(0, .02));
    });
    test('881 $size ${type.name} $angleDeg: characterize unresolved generic spacing and shrink differences', () {
      final layout = b.calculateOffsetLayout(verticalOffset: height, angleDeg: angleDeg,
        distanceToObstruction: 100, requestedFinishedOverallLength: 120,
        layoutDirection: b.OffsetLayoutDirection.pastObstruction);
      expect(layout.distanceBetweenBends - l1, greaterThan(1 / 16));
      expect(layout.shrink, closeTo(height * math.tan(angle / 2), 1e-12));
      expect(layout.shrink - smooth.shrink, greaterThan(1 / 16));
      final od = (type == b.ConduitType.emt ? b.emtOD : b.grcOD)[size]!;
      final saddle = b.calculateSaddle3Point(centerDistance: 60, height: height,
        angleDeg: angleDeg, pipeOD: od, clr: model.clr, deduct: model.deduct,
        runLength: 120, method: b.BendingMethod.centerline);
      // Integrate in increasing tape distance; display labels run far-to-near.
      final saddlePath = trace([saddle.markC, saddle.markB, saddle.markA],
        [angle, -2 * angle, angle], model.clr);
      expect((saddlePath.crestY - height).abs(), greaterThan(1 / 16));
      rows.add({'size': size, 'material': type.name, 'nominalClr': model.clr,
        'height': height, 'outsideAngle': angleDeg,
        'chartRadius': r, 'chartSpacing': l1, 'genericSpacing': layout.distanceBetweenBends,
        'finiteSpacing': smooth.spacing, 'genericShrink': layout.shrink,
        'finiteShrink': smooth.shrink, 'chartSaddleMarks': [60-z,60-z+l1,60-z+l1+l2],
        'currentSaddleCenterMarks': [saddle.markA,saddle.markB,saddle.markC],
        'currentSaddleHeightError': saddlePath.crestY - height,
        'currentSaddleCenterError': saddlePath.crestX - 60,
        'currentSaddleShrink': saddle.cutLength - 120,
        'finiteSaddleShrink': 2 * smooth.shrink});
    });
  }
  test('555 additional-table sample distinguishes basic multiplier from finite bend spacing', () {
    final sample = fixture['sample555'] as Map;
    final model = b.matchingBenderModels(brand: b.greenlee555CxDxSingleBrand,
      conduitSize: '1.0', conduitType: b.ConduitType.emt).single;
    final smooth = finite(12, math.pi / 6, model.clr, 0);
    expect(smooth.spacing, closeTo(sample['l1'] as num, .006));
    expect(smooth.l2, closeTo(sample['l2'] as num, 1 / 16));
    expect(24 - (sample['l1'] as num), greaterThan(1 / 16));
    // This does not establish every 555 group's native mark-zero reference.
  });
  test('round once at output; rounding mark spacing repeatedly accumulates error', () {
    final value = 23.797302439330164;
    expect(RackState.inchFmt(value), '23 13/16"');
    expect(tape(60 + 3 * value), isNot(60 + 3 * tape(value)));
  });
  test('write worked-case audit results', () {
    final file = File('build/greenlee-layout-comparison.json');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(rows));
    expect(rows, hasLength((fixture['cases'] as List).length));
  });
}

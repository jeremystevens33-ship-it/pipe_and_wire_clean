import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;
import 'package:pipe_and_wire_clean/rack_state.dart';

void main() {
  for (final rolling in [false, true]) {
  for (final angle in [10.0, 15.0, 22.5, 30.0, 45.0, 60.0]) {
    for (final direction in [-1, 1]) {
      for (final layout in b.OffsetLayoutDirection.values) {
        for (final method in b.BendingMethod.values) {
          test('${rolling ? 'rolling' : 'standard'} $angle degree ${direction == -1 ? 'left' : 'right'} ${layout.name} ${method.name} preserves perpendicular rack spacing', () {
            // Deliberately unequal centers prevent a constant-step or pipe-index
            // calculation from passing. These calculation-plane coordinates
            // are viewed from the measuring end; the strip now shows the
            // approaching end looking forward, mirroring this coordinate view.
            const centers = [0.0, 2.922, 6.25, 10.0, 13.5];
            final rack = RackState()
              ..setPipeProgressionOffsets(centers, sizes: List.filled(5, '3/4"'))
              ..setCalcMode(rolling ? RackCalcMode.rollingOffset : RackCalcMode.parallelOffset)
              ..setParallel90BenderData(gain: 2.5, takeup: 6, clr: 5, pipeOD: .922)
              ..setBendingMethod(method, arrow: method == b.BendingMethod.centerline)
              ..setOffsetDirection(direction)
              ..setFullStick(true)
              ..setOffsetInputs(distanceToObstruction: 85, offsetHeightValue: 8,
                  overallLengthValue: 120, bendAngleValue: angle, layoutDirection: layout);
            addTearDown(rack.dispose);
            if (rolling) {
              rack.setRollingOffsetInputs(distanceToObstruction: 85,
                  verticalOffset: 6, horizontalOffset: 8,
                  overallLengthValue: 120, bendAngleValue: angle,
                  layoutDirection: layout);
            }
            final radians = angle * math.pi / 180;
            // A unit normal to the sloping run, derived from its direction.
            final normalX = -direction * math.sin(radians);
            final normalY = math.cos(radians);
            for (var i = 1; i < centers.length; i++) {
              final pipe = rack.allConduits[i];
              final previous = rack.allConduits[i - 1];
              final gap = centers[i] - centers[i - 1];
              // Rolling P1 stays on the right in both views, so subsequent
              // pipes always step left. Standard views mirror their pipe order.
              final lateralStep = rolling ? -gap : -direction * gap;
              for (final forwardStep in [pipe.markA - previous.markA,
                  pipe.markB - previous.markB]) {
                // Project the displacement between corresponding bend points
                // onto the sloping run's normal. The spacing must still equal
                // the incoming rack's spacing, in either mirrored direction.
                final separation = normalX * forwardStep + normalY * lateralStep;
                expect(separation, closeTo(lateralStep, 1e-8));
                expect(forwardStep, rolling && direction == -1 ? lessThan(0) : greaterThan(0));
              }
              expect(pipe.markA - pipe.markB,
                  closeTo(previous.markA - previous.markB, 1e-8));
              expect(pipe.ol, previous.ol);
              expect(pipe.measureFromTail, previous.measureFromTail);
              expect(rack.graduationForPipe(i), closeTo(pipe.markA - previous.markA, 1e-8));
            }
          });
        }
      }
    }
  }
  }

  test('Left rolling 70/58 reference decreases to 69/57 on the next-left pipe', () {
    final tanHalf = math.tan(15 * math.pi / 180);
    final rack = RackState()
      ..setPipeProgressionOffsets([0, 1 / tanHalf, 2 / tanHalf],
          sizes: List.filled(3, '3/4"'))
      ..setCalcMode(RackCalcMode.rollingOffset)
      ..setBendingMethod(b.BendingMethod.centerline, arrow: true)
      ..setOffsetDirection(-1)
      ..setFullStick(true)
      ..setRollingOffsetInputs(distanceToObstruction: 70 - 6 * tanHalf,
          verticalOffset: math.sqrt(20), horizontalOffset: 4,
          overallLengthValue: 120, bendAngleValue: 30);
    addTearDown(rack.dispose);
    for (var i = 0; i < 3; i++) {
      expect(rack.allConduits[i].markA, closeTo(70.0 - i, 1e-8));
      expect(rack.allConduits[i].markB, closeTo(58.0 - i, 1e-8));
      expect(rack.allConduits[i].ol, 120);
    }
    expect(rack.graduationForPipe(1), closeTo(-1, 1e-8));
  });

  for (final direction in [0, 2]) {
    test('straight ${direction == 0 ? 'up' : 'down'} offset has no lateral graduation', () {
      final rack = RackState()
        ..setPipeProgressionOffsets([0, 2.922, 5.844], sizes: List.filled(3, '3/4"'))
        ..setCalcMode(RackCalcMode.parallelOffset)
        ..setBendingMethod(b.BendingMethod.centerline, arrow: true)
        ..setOffsetDirection(direction)
        ..setFullStick(true)
        ..setOffsetInputs(distanceToObstruction: 85, offsetHeightValue: 8,
            overallLengthValue: 120, bendAngleValue: 30);
      addTearDown(rack.dispose);
      expect(rack.allConduits.map((p) => p.markA).toSet().length, 1);
      expect(rack.allConduits.map((p) => p.markB).toSet().length, 1);
      expect(rack.graduationForPipe(1), 0);
    });
  }
}

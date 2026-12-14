import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;
import 'package:pipe_and_wire_clean/rack_state.dart';

void main() {
  final ideal = b.matchingBenderModels(brand: 'Ideal', conduitSize: '0.75',
      conduitType: b.ConduitType.emt).single;
  RackState rack({Kick90RackStyle style = Kick90RackStyle.parallel,
      b.BendingMethod method = b.BendingMethod.notch, double leg = 65}) => RackState()
    ..setPipeProgressionOffsets([0, 2, 4], sizes: ['3/4"', '3/4"', '3/4"'])
    ..assignBenderToSize(ideal)
    ..setCalcMode(RackCalcMode.kick90)
    ..setKick90Inputs(stub: 12, height: 3, angle: 45, leg: leg,
        matchBendDistance: 16, gain: ideal.gain, takeup: ideal.deduct,
        clr: ideal.clr, pipeOD: b.emtOD['0.75']!, method: method,
        style: style, size: '3/4"');

  test('parallel rack previews only common viable angles without mutating live state', () {
    final source = rack();
    addTearDown(source.dispose);
    source.select(2);
    final before = jsonEncode(source.toProjectJson((_) => 0));
    var notifications = 0;
    source.addListener(() => notifications++);
    final options = source.previewKickAngles();
    expect(options.where((o) => o.enabled).map((o) => o.angle), [10, 15, 22.5]);
    expect(options.singleWhere((o) => o.angle == 45).reason, contains('P1:'));
    expect(jsonEncode(source.toProjectJson((_) => 0)), before);
    expect(notifications, 0);
    final candidate = options.singleWhere((o) => o.angle == 22.5);
    expect(candidate.pipes.length, 3);
    expect(candidate.straightAfterKick, greaterThan(12));
  });

  for (final style in [Kick90RackStyle.parallel, Kick90RackStyle.perpendicular,
      Kick90RackStyle.sameAngle, Kick90RackStyle.sameAngleSamePlane]) {
    for (final method in b.BendingMethod.values) {
      test('${style.name}/${method.name} preview matches normal recalculation from box', () {
        final source = rack(style: style, method: method);
        addTearDown(source.dispose);
        source.setIsFromBox(true);
        source.setDistanceFromBox(5);
        source.isBenderDirectionReversed = true;
        source.forceRefresh();
        final options = source.previewKickAngles();
        for (final candidate in options) {
          source.setKick90Inputs(stub: 12, height: 3, angle: candidate.angle, leg: 65,
              matchBendDistance: 16, gain: ideal.gain, takeup: ideal.deduct,
              clr: ideal.clr, pipeOD: b.emtOD['0.75']!, method: method,
              style: style, size: '3/4"');
          expect(candidate.clearanceAdvisory, source.kickClearanceWarning);
          for (var i = 0; i < 3; i++) {
            expect(candidate.pipes[i].markA, source.allConduits[i].markA);
            expect(candidate.pipes[i].markB, source.allConduits[i].markB);
            expect(candidate.pipes[i].markC, source.allConduits[i].ol);
          }
        }
      });
    }
  }

  test('an outside pipe with insufficient tail blocks the common angle', () {
    final source = rack(style: Kick90RackStyle.perpendicular, leg: 42);
    addTearDown(source.dispose);
    // Forward keeps the cut fixed but moves outside kick marks outward.
    var demonstrated = false;
    for (var leg = 25.0; leg <= 60; leg += 0.5) {
      source.setKick90Inputs(stub: 12, height: 3, angle: 45, leg: leg,
        matchBendDistance: 16, gain: ideal.gain, takeup: ideal.deduct,
        clr: ideal.clr, pipeOD: b.emtOD['0.75']!, method: b.BendingMethod.notch,
        style: Kick90RackStyle.perpendicular, size: '3/4"');
      for (final candidate in source.previewKickAngles()) {
        final blocked = candidate.findings.where((f) => f.code == 'shortKickTail').toList();
        if (candidate.curveGap >= 0 && blocked.isNotEmpty &&
            blocked.every((f) => !f.message.startsWith('P1:'))) {
          expect(candidate.enabled, isFalse);
          demonstrated = true;
          break;
        }
      }
      if (demonstrated) break;
    }
    expect(demonstrated, isTrue);
  });

  test('distance-driven layouts do not offer ineffective angle choices', () {
    for (final style in [Kick90RackStyle.sameStart, Kick90RackStyle.sameStartSamePlane]) {
      final source = rack(style: style);
      expect(source.canPreviewKickAngles, isFalse);
      expect(source.previewKickAngles(), isEmpty);
      source.dispose();
    }
  });
}

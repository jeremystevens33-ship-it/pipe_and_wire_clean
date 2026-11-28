import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;
import 'package:pipe_and_wire_clean/bender_fit.dart' as fit;
import 'package:pipe_and_wire_clean/rack_state.dart';

void main() {
  for (final type in [b.ConduitType.emt, b.ConduitType.rigid]) {
    for (final size in ['2.5', '3.0', '3.5', '4.0']) {
      final model = b.matchingBenderModels(brand: b.greenlee881CtOneShotBrand,
        conduitSize: size, conduitType: type).single;
      final od = (type == b.ConduitType.emt ? b.emtOD : b.grcOD)[size]!;
      final minimum = math.max(fit.minimumBenderStub(model)!,
        model.deduct + fit.minimumBenderMarkFromEnd(model)!);
      for (final delta in [-1 / 16, 0.0, 1 / 16]) {
        test('881 $size ${type.name} Max Stub at minimum $delta', () {
          final rack = RackState();
          addTearDown(rack.dispose);
          rack.setConduitType(type == b.ConduitType.emt ? 'EMT' : 'RMC');
          rack.setPipeProgressionOffsets([0], sizes: ['$size"']);
          rack.assignBenderToSize(model);
          rack.setCalcMode(RackCalcMode.kick90);
          final leg = 120 + model.gain - 24 * math.tan(math.pi / 12) - minimum - delta;
          void setStub(double stub) => rack.setKick90Inputs(stub: stub,
            height: 24, angle: 30, leg: leg, matchBendDistance: 24,
            gain: model.gain, takeup: model.deduct, clr: model.clr, pipeOD: od,
            method: b.BendingMethod.hook, style: Kick90RackStyle.sameAngle,
            size: '$size"');
          setStub(60);
          final candidate = rack.maximumKickStub();
          if (delta < 0) {
            expect(candidate, isNull);
            expect(rack.kickStubLength, 60);
          } else {
            expect(candidate, closeTo(minimum + delta, 1e-8));
            setStub(candidate!);
            expect(rack.current.ol, closeTo(120, 1e-8));
            expect(rack.current.markA, greaterThanOrEqualTo(fit.minimumBenderMarkFromEnd(model)! - 1e-8));
            expect(rack.kickLegLength, leg);
          }
        });
      }
    }
  }

  test('Max Pipe automatically uses the end meeting hydraulic minimums', () {
    final model = b.matchingBenderModels(brand: b.greenlee881CtOneShotBrand,
      conduitSize: '3.0', conduitType: b.ConduitType.emt).single;
    final rack = RackState();
    addTearDown(rack.dispose);
    rack.setPipeProgressionOffsets([0], sizes: ['3"']);
    rack.assignBenderToSize(model);
    rack.setCalcMode(RackCalcMode.parallel90);
    rack.setStubLength(26 + 15 / 16);
    rack.setLegLength(40);
    final maximum = rack.parallel90MaxFittingLegLength;
    expect(maximum, isNotNull);
    rack.setLegLength(maximum!);
    expect(rack.current.ol, closeTo(120, 1e-8));
    expect(rack.current.measureFromTail, isTrue);
    expect(rack.current.markA, greaterThanOrEqualTo(3));
    expect(rack.benderFitWarning, isNot(contains('minimum 27"')));
  });

  test('Max Pipe rejects geometry that cannot fit on one stick', () {
    final model = b.matchingBenderModels(brand: b.greenlee881CtOneShotBrand,
      conduitSize: '4.0', conduitType: b.ConduitType.rigid).single;
    final rack = RackState();
    addTearDown(rack.dispose);
    rack.setConduitType('RMC');
    rack.setPipeProgressionOffsets([0, 8], sizes: ['4"', '4"']);
    rack.assignBenderToSize(model);
    rack.setCalcMode(RackCalcMode.parallel90);
    rack.setStubLength(118);
    rack.setLegLength(50);
    expect(rack.parallel90MaxFittingLegLength, isNull);
    expect(rack.planPanelDrop90(null), isNull);
    expect(rack.parallel90Leg, 50);
  });

  test('Max Stub checks the larger hydraulic pipe, not only the first bender', () {
    final rack = RackState();
    addTearDown(rack.dispose);
    rack.setPipeProgressionOffsets([0, 4], sizes: ['3"', '4"']);
    for (final size in ['3.0', '4.0']) {
      rack.assignBenderToSize(b.matchingBenderModels(brand: b.greenlee881CtOneShotBrand,
        conduitSize: size, conduitType: b.ConduitType.emt).single);
    }
    final model = b.matchingBenderModels(brand: b.greenlee881CtOneShotBrand,
      conduitSize: '3.0', conduitType: b.ConduitType.emt).single;
    rack.setCalcMode(RackCalcMode.kick90);
    void setLeg(double leg) => rack.setKick90Inputs(stub: 60,
      height: 24, angle: 30, leg: leg, matchBendDistance: 24,
      gain: model.gain, takeup: model.deduct, clr: model.clr,
      pipeOD: b.emtOD['3.0']!, method: b.BendingMethod.hook,
      style: Kick90RackStyle.sameAngle, size: '3"');
    setLeg(60);
    final longest = rack.allConduits.map((p) => p.ol).reduce(math.max);
    final candidate = 60 + 120 - longest;
    setLeg(60 + candidate - 30);
    expect(rack.maximumKickStub(), isNull);
    setLeg(60);
    expect(rack.maximumKickStub(), isNotNull);
  });
}

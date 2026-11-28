import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/ohms_workbench_math.dart';

void main() {
  for (final spec in [
    (PowerSupply.dc, false, 1.0, 120.0, 1200.0, 12.0),
    (PowerSupply.acSingle, false, .8, 120.0, 960.0, 12.0),
    (PowerSupply.acThree, false, .8, math.sqrt(3) * 120, 2880.0, 12.0),
    (PowerSupply.acThree, true, .8, math.sqrt(3) * 120, 2880.0, 36.0),
  ]) {
    for (var a = 0; a < 4; a++) {
      for (var b = a + 1; b < 4; b++) {
        test('${spec.$1} delta ${spec.$2} known pair $a/$b', () {
          final expected = {
            ElectricalValue.volts: spec.$4,
            ElectricalValue.amps: 10.0,
            ElectricalValue.watts: spec.$5,
            ElectricalValue.ohms: spec.$6
          };
          final result = OhmsWorkbenchMath.solve(known: {
            ElectricalValue.values[a]: expected[ElectricalValue.values[a]]!,
            ElectricalValue.values[b]: expected[ElectricalValue.values[b]]!,
          }, supply: spec.$1, delta: spec.$2, powerFactor: spec.$3);
          for (final field in ElectricalValue.values) {
            expect(result.values[field], closeTo(expected[field]!, 1e-8));
          }
          expect(result.apparentVA, closeTo(spec.$5 / spec.$3, 1e-8));
        });
      }
    }
  }
  test('rejects insufficient, invalid and overflowing inputs and invalid AC PF',
      () {
    for (final value in [0.0, -1.0, double.nan, double.infinity]) {
      expect(
          () => OhmsWorkbenchMath.solve(
              known: {ElectricalValue.volts: value, ElectricalValue.amps: 10}),
          throwsArgumentError);
    }
    expect(() => OhmsWorkbenchMath.solve(known: {ElectricalValue.volts: 120}),
        throwsArgumentError);
    for (final pf in [0.0, -.1, 1.01, double.nan, double.infinity]) {
      expect(
          () => OhmsWorkbenchMath.solve(
              known: {ElectricalValue.volts: 120, ElectricalValue.amps: 10},
              supply: PowerSupply.acSingle,
              powerFactor: pf),
          throwsArgumentError);
    }
    expect(
        () => OhmsWorkbenchMath.solve(
            known: {ElectricalValue.volts: 1e308, ElectricalValue.amps: 1e308}),
        throwsArgumentError);
  });
}

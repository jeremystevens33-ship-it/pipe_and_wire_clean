import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/power_formulas.dart';

void main() {
  test('AC examples use ohms, henries, hertz and farads', () {
    expect(PowerFormulas.solveImpedance(3, 4), 5);
    expect(PowerFormulas.solveImpedance(3, -4), 5);
    expect(PowerFormulas.solveImpedance(0, 0), 0);
    // 50 mH at 60 Hz: XL = 18.8495559 ohms.
    expect(PowerFormulas.solveInductiveReactance(60, .05),
        closeTo(18.8495559, 1e-7));
    expect(PowerFormulas.solveInductance(18.8495559, 60), closeTo(.05, 1e-9));
    expect(PowerFormulas.solveFrequencyFromInductiveReactance(18.8495559, .05),
        closeTo(60, 1e-6));
    // 100 microfarads at 60 Hz has XC = 26.52582385 ohms.
    expect(
        PowerFormulas.solveCapacitance(60, 26.52582385), closeTo(.0001, 1e-12));
  });

  for (final invalid in [0.0, -1.0, double.nan, double.infinity]) {
    test('AC component tools reject invalid input $invalid', () {
      final calculations = <double Function()>[
        () => PowerFormulas.solveInductiveReactance(invalid, .05),
        () => PowerFormulas.solveInductiveReactance(60, invalid),
        () => PowerFormulas.solveInductance(invalid, 60),
        () => PowerFormulas.solveInductance(5, invalid),
        () => PowerFormulas.solveCapacitance(invalid, 5),
        () => PowerFormulas.solveCapacitance(60, invalid),
        () => PowerFormulas.solveFrequencyFromInductiveReactance(invalid, .05),
        () => PowerFormulas.solveFrequencyFromInductiveReactance(5, invalid),
      ];
      for (final calculate in calculations) {
        expect(calculate, throwsArgumentError);
      }
    });
  }

  test('AC tools reject numerical overflow instead of showing zero/infinity',
      () {
    expect(
        () => PowerFormulas.solveImpedance(1e308, 1e308), throwsArgumentError);
    expect(() => PowerFormulas.solveInductiveReactance(1e308, 1e308),
        throwsArgumentError);
    expect(() => PowerFormulas.solveCapacitance(1e308, 1e308),
        throwsArgumentError);
    expect(
        () => PowerFormulas.solveFrequencyFromInductiveReactance(1e308, 1e-308),
        throwsArgumentError);
  });

  test('power examples retain total power and motor efficiency conventions',
      () {
    expect(
        PowerFormulas.solveWatts(
            volts: 120, amps: 10, pf: .8, isThreePhase: false),
        960);
    expect(
        PowerFormulas.solveKVA(volts: 120, amps: 10, isThreePhase: false), 1.2);
    expect(
        PowerFormulas.solveMotorAmps(
            hp: 5, volts: 230, efficiency: .85, pf: .9, isThreePhase: false),
        closeTo(21.1992, .0001));
  });
}

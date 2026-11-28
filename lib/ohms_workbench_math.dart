import 'dart:math' as math;

enum PowerSupply { dc, acSingle, acThree }

enum ElectricalValue { volts, amps, watts, ohms }

/// Positive, steady DC or balanced sinusoidal AC magnitudes. AC ohms are
/// impedance magnitude per load phase, not resistance. Three-phase voltage
/// and current are line quantities; watts are total across all three phases.
/// Reference: Iowa State, Applied Industrial Electricity, AC Wye/Delta and
/// Reactive Power chapters: https://iastate.pressbooks.pub/electriccircuits/
class OhmsSolution {
  final Map<ElectricalValue, double> values;
  final double apparentVA;
  final double powerFactor;
  final double powerMultiplier;
  final double impedanceMultiplier;
  final List<String> steps;
  const OhmsSolution(this.values, this.apparentVA, this.powerFactor,
      this.powerMultiplier, this.impedanceMultiplier, this.steps);
}

class OhmsWorkbenchMath {
  static OhmsSolution solve({
    required Map<ElectricalValue, double> known,
    PowerSupply supply = PowerSupply.dc,
    double powerFactor = 1,
    bool delta = false,
  }) {
    if (known.length != 2 || known.values.any((v) => !v.isFinite || v <= 0)) {
      throw ArgumentError('Enter two positive, finite known values.');
    }
    if (supply != PowerSupply.dc &&
        (!powerFactor.isFinite || powerFactor <= 0 || powerFactor > 1)) {
      throw ArgumentError('Power factor must be greater than 0 and at most 1.');
    }
    final pf = supply == PowerSupply.dc ? 1.0 : powerFactor;
    final k = supply == PowerSupply.acThree ? math.sqrt(3) : 1.0;
    final q = supply == PowerSupply.acThree
        ? (delta ? 1 / math.sqrt(3) : math.sqrt(3))
        : 1.0;
    var v = known[ElectricalValue.volts];
    var i = known[ElectricalValue.amps];
    final p = known[ElectricalValue.watts];
    final z = known[ElectricalValue.ohms];
    final steps = <String>[];
    if (v != null && i != null) {
      steps.add('Use the entered voltage and current.');
    } else if (v != null && p != null) {
      i = p / (k * v * pf);
      steps.add('I = P ÷ (k × V × PF)');
    } else if (v != null && z != null) {
      i = v / (q * z);
      steps.add('I = V ÷ (q × Ω)');
    } else if (i != null && p != null) {
      v = p / (k * i * pf);
      steps.add('V = P ÷ (k × I × PF)');
    } else if (i != null && z != null) {
      v = q * i * z;
      steps.add('V = q × I × Ω');
    } else if (p != null && z != null) {
      i = math.sqrt(p / (k * q * z * pf));
      v = q * i * z;
      steps.addAll(['I = √[P ÷ (k × q × Ω × PF)]', 'V = q × I × Ω']);
    } else {
      throw ArgumentError('Choose two different electrical quantities.');
    }
    final values = {
      ElectricalValue.volts: v,
      ElectricalValue.amps: i,
      ElectricalValue.watts: k * v * i * pf,
      ElectricalValue.ohms: v / (q * i),
    };
    final va = k * v * i;
    if (values.values.any((n) => !n.isFinite || n <= 0) || !va.isFinite) {
      throw ArgumentError('These values exceed the supported numeric range.');
    }
    steps.addAll(['P = k × V × I × PF', 'Ω = V ÷ (q × I)']);
    return OhmsSolution(Map.unmodifiable(values), va, pf, k, q, steps);
  }
}

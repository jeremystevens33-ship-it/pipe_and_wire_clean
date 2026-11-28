import 'dart:math' as math;
import 'dwelling_hvac_math.dart';
import 'dwelling_motor_math.dart';

const dwellingMotorCurrentBases = [
  'Motor FLC selected under Article 430',
  'Compressor current selected under Article 440',
  'Practice estimate — not verified FLC/RLA',
];

/// An individual motor component of a load already present in the worksheet.
/// A source snapshot must still match before the UI accepts the component.
class DwellingMotorComponent {
  DwellingMotorComponent(
      {required this.name,
      required this.sourceKey,
      required this.amps,
      required this.volts,
      required this.currentBasis,
      this.assumed = false}) {
    if (name.trim().isEmpty ||
        sourceKey.isEmpty ||
        !dwellingMotorCurrentBases.contains(currentBasis) ||
        (currentBasis == dwellingMotorCurrentBases.last && !assumed)) {
      throw ArgumentError(
          'Identify the motor, existing load and current basis.');
    }
    DwellingMotorAllowance(amps: amps, volts: volts);
  }
  final String name, sourceKey, currentBasis;
  final double amps, volts;
  final bool assumed;
  double get va => amps * volts;
  Map<String, dynamic> toJson() => {
        'name': name,
        'sourceKey': sourceKey,
        'amps': amps,
        'volts': volts,
        'currentBasis': currentBasis,
        'assumed': assumed
      };
  factory DwellingMotorComponent.fromJson(Map<String, dynamic> data) =>
      DwellingMotorComponent(
          name: data['name'] as String,
          sourceKey: data['sourceKey'] as String,
          amps: (data['amps'] as num).toDouble(),
          volts: (data['volts'] as num).toDouble(),
          currentBasis: data['currentBasis'] as String,
          assumed: data['assumed'] as bool);
}

class DwellingMotorInMode {
  DwellingMotorInMode({required this.va, required this.use}) {
    if (!va.isFinite || va <= 0 || !(va * 1.25).isFinite) {
      throw ArgumentError('Invalid motor load.');
    }
  }
  final double va;
  final HvacUse use;
}

/// Motors are components already counted in the category base loads.
/// Apply one largest-motor increment inside each permissible operating case;
/// never add the component base a second time or reduce the motor increment
/// with a fixed-appliance demand factor.
class DwellingServiceDemand2023 {
  DwellingServiceDemand2023(
      {required this.commonVa,
      required this.hvac,
      required Iterable<DwellingMotorInMode> motors,
      this.otherDemandVa = 0})
      : motors = List.unmodifiable(motors) {
    if (!commonVa.isFinite ||
        commonVa < 0 ||
        !otherDemandVa.isFinite ||
        otherDemandVa < 0 ||
        !demandVa.isFinite) {
      throw ArgumentError('Invalid or excessive service demand.');
    }
  }
  final double commonVa, otherDemandVa;
  final DwellingHvacBase2023 hvac;
  final List<DwellingMotorInMode> motors;
  double largestMotor(HvacUse? mode) => motors
      .where((motor) =>
          mode == null || motor.use == HvacUse.both || motor.use == mode)
      .fold(0.0, (largest, motor) => math.max(largest, motor.va));
  // 2023 220.60 explicitly calls out a smaller noncoincident A/C load.
  // A complete A/C input can contain more than one motor. When it is on the
  // smaller raw operating side, use the entered A/C group as a conservative
  // comparison floor rather than silently treating it as a compressor alone.
  double _smallerAcGroup(HvacUse mode) {
    if (!hvac.noncoincidentConfirmed) return 0;
    final smaller = mode == HvacUse.heating
        ? hvac.heatingScenarioVa < hvac.coolingScenarioVa
        : hvac.coolingScenarioVa < hvac.heatingScenarioVa;
    if (!smaller) return 0;
    return hvac.entries
        .where((e) =>
            e.use == mode &&
            (e.kind == HvacEquipmentKind.airConditioner ||
                e.kind == HvacEquipmentKind.heatPump))
        .fold(0.0, (sum, e) => sum + e.load.connectedVa);
  }

  bool get usesCompleteAcComparisonFloor =>
      _smallerAcGroup(HvacUse.heating) > largestMotor(HvacUse.heating) ||
      _smallerAcGroup(HvacUse.cooling) > largestMotor(HvacUse.cooling);
  double get heatingMotorExtraVa =>
      math.max(
          largestMotor(HvacUse.heating), _smallerAcGroup(HvacUse.heating)) *
      .25;
  double get coolingMotorExtraVa =>
      math.max(
          largestMotor(HvacUse.cooling), _smallerAcGroup(HvacUse.cooling)) *
      .25;
  double get heatingWithMotorVa => hvac.heatingScenarioVa + heatingMotorExtraVa;
  double get coolingWithMotorVa => hvac.coolingScenarioVa + coolingMotorExtraVa;
  double get equipmentWithMotorVa => hvac.noncoincidentConfirmed
      ? math.max(heatingWithMotorVa, coolingWithMotorVa)
      : hvac.connectedVa + largestMotor(null) * .25;
  double get motorAndComparisonAdjustmentVa =>
      equipmentWithMotorVa - hvac.baseVa;
  double get demandVa => commonVa + otherDemandVa + equipmentWithMotorVa;
  double get equivalentAmps240 => demandVa / 240;

  /// Load-based rating only; not conductor selection, leg balancing, equipment
  /// suitability, available fault-current or an installation approval.
  int? get loadBasedServiceRating {
    for (final rating in [
      100,
      110,
      125,
      150,
      175,
      200,
      225,
      250,
      300,
      350,
      400
    ]) {
      if (rating >= equivalentAmps240) return rating;
    }
    return null;
  }
}

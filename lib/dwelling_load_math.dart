import 'dart:math' as math;

enum ApplianceRatingBasis { va, amps, watts, kilowatts, kva }

enum EquipmentNeutral { unknown, none, mixed }

/// Single-phase appliance input rating, before quantity or demand factors.
class ApplianceNameplate {
  ApplianceNameplate(
      {required this.basis,
      required this.value,
      this.volts,
      this.powerFactor}) {
    if (!value.isFinite ||
        value <= 0 ||
        (volts != null && (!volts!.isFinite || volts! <= 0)) ||
        (basis == ApplianceRatingBasis.amps &&
            (volts == null || !volts!.isFinite || volts! <= 0)) ||
        (isWatts &&
            powerFactor != null &&
            (!powerFactor!.isFinite ||
                powerFactor! <= 0 ||
                powerFactor! > 1)) ||
        !va.isFinite) {
      throw ArgumentError(
          'Enter a positive input rating and valid voltage or power factor.');
    }
  }
  final ApplianceRatingBasis basis;
  final double value;
  final double? volts, powerFactor;
  double get va => switch (basis) {
        ApplianceRatingBasis.va => value,
        ApplianceRatingBasis.amps => value * volts!,
        ApplianceRatingBasis.watts => value / (powerFactor ?? 1),
        ApplianceRatingBasis.kilowatts => value * 1000 / (powerFactor ?? 1),
        ApplianceRatingBasis.kva => value * 1000,
      };
  bool get isWatts =>
      basis == ApplianceRatingBasis.watts ||
      basis == ApplianceRatingBasis.kilowatts;
  String get unitLabel => switch (basis) {
        ApplianceRatingBasis.va => 'VA',
        ApplianceRatingBasis.amps => 'A',
        ApplianceRatingBasis.watts => 'W',
        ApplianceRatingBasis.kilowatts => 'kW',
        ApplianceRatingBasis.kva => 'kVA',
      };
  // Explicit Annex D-style worksheet convention, not measured apparent power.
  bool get usesWorksheetAssumption => isWatts && powerFactor == null;
  Map<String, dynamic> toJson() =>
      {'basis': basis.name, 'value': value, 'volts': volts, 'pf': powerFactor};
  factory ApplianceNameplate.fromJson(Map<String, dynamic> data) =>
      ApplianceNameplate(
          basis: ApplianceRatingBasis.values.byName(data['basis'] as String),
          value: (data['value'] as num).toDouble(),
          volts: (data['volts'] as num?)?.toDouble(),
          powerFactor: (data['pf'] as num?)?.toDouble());
}

/// 2023 NEC standard-method general-load portion only.
/// It is not the complete dwelling service or neutral calculation.
class DwellingGeneralLoad2023 {
  DwellingGeneralLoad2023(
      {required this.areaSquareFeet,
      this.smallApplianceCircuits = 2,
      this.laundryCircuits = 1}) {
    if (!areaSquareFeet.isFinite ||
        areaSquareFeet <= 0 ||
        smallApplianceCircuits < 2 ||
        laundryCircuits < 1 ||
        !connectedVa.isFinite) {
      throw ArgumentError(
          'Enter positive floor area, at least two small-appliance circuits and one laundry circuit.');
    }
  }

  final double areaSquareFeet;
  final int smallApplianceCircuits, laundryCircuits;
  double get lightingVa => areaSquareFeet * 3; // 220.41
  double get smallApplianceVa => smallApplianceCircuits * 1500.0; // 220.52(A)
  double get laundryVa => laundryCircuits * 1500.0; // 220.52(B)
  double get connectedVa => lightingVa + smallApplianceVa + laundryVa;
  double get firstTierVa => math.min(connectedVa, 3000);
  double get middleTierVa => math.min(math.max(connectedVa - 3000, 0), 117000);
  double get remainingTierVa => math.max(connectedVa - 120000, 0);
  // Table 220.45, dwelling row. 220.52 permits inclusion of these circuit
  // allowances in the general-lighting group for applying the demand factors.
  double get demandVa =>
      firstTierVa + middleTierVa * 0.35 + remainingTierVa * 0.25;
}

/// Only fixed appliances belonging in 220.53; excluded equipment belongs in
/// its own calculation section. Eligibility is explicitly confirmed by user.
class DwellingAppliance {
  DwellingAppliance(
      {required this.name,
      required this.unitVa,
      this.quantity = 1,
      this.qualifies = false,
      this.assumed = false,
      this.neutralUse = EquipmentNeutral.unknown,
      this.motorAmps,
      this.motorVolts,
      this.nameplate}) {
    if (name.trim().isEmpty ||
        !unitVa.isFinite ||
        unitVa <= 0 ||
        quantity < 1 ||
        (motorAmps != null &&
            (!motorAmps!.isFinite ||
                motorAmps! <= 0 ||
                motorVolts == null ||
                !motorVolts!.isFinite ||
                motorVolts! <= 0 ||
                motorAmps! * motorVolts! > unitVa + .01)) ||
        (motorAmps == null && motorVolts != null) ||
        !(unitVa * quantity).isFinite ||
        (nameplate != null &&
            (nameplate!.va - unitVa).abs() > unitVa.abs() * 1e-10)) {
      throw ArgumentError(
          'Enter an appliance name, positive VA and whole quantity.');
    }
  }
  final String name;
  final double unitVa;
  final int quantity;
  final bool qualifies, assumed;
  final EquipmentNeutral neutralUse;
  final double? motorAmps, motorVolts;
  final ApplianceNameplate? nameplate;
  double get connectedVa => unitVa * quantity;
  Map<String, dynamic> toJson() => {
        'name': name,
        'va': unitVa,
        'quantity': quantity,
        'qualifies': qualifies,
        'assumed': assumed,
        if (neutralUse != EquipmentNeutral.unknown)
          'neutralUse': neutralUse.name,
        if (motorAmps != null) 'motorAmps': motorAmps,
        if (motorVolts != null) 'motorVolts': motorVolts,
        if (nameplate != null) 'nameplate': nameplate!.toJson(),
      };
  factory DwellingAppliance.fromJson(Map<String, dynamic> data) =>
      DwellingAppliance(
          name: data['name'] as String,
          unitVa: (data['va'] as num).toDouble(),
          quantity: data['quantity'] as int,
          qualifies: data['qualifies'] as bool,
          assumed: data['assumed'] as bool,
          neutralUse: data['neutralUse'] == null
              ? EquipmentNeutral.unknown
              : EquipmentNeutral.values.byName(data['neutralUse'] as String),
          motorAmps: (data['motorAmps'] as num?)?.toDouble(),
          motorVolts: (data['motorVolts'] as num?)?.toDouble(),
          nameplate: data['nameplate'] == null
              ? null
              : ApplianceNameplate.fromJson(
                  Map<String, dynamic>.from(data['nameplate'] as Map)));
}

class DwellingApplianceLoad2023 {
  DwellingApplianceLoad2023(Iterable<DwellingAppliance> entries)
      : entries = List.unmodifiable(entries) {
    if (!connectedVa.isFinite) {
      throw ArgumentError('Appliance total is too large.');
    }
  }
  final List<DwellingAppliance> entries;
  int get qualifyingCount =>
      entries.where((e) => e.qualifies).fold(0, (sum, e) => sum + e.quantity);
  double get qualifyingVa => entries
      .where((e) => e.qualifies)
      .fold(0.0, (sum, e) => sum + e.connectedVa);
  double get fullDemandVa => entries
      .where((e) => !e.qualifies)
      .fold(0.0, (sum, e) => sum + e.connectedVa);
  double get connectedVa => qualifyingVa + fullDemandVa;
  double get factor => qualifyingCount >= 4 ? .75 : 1;
  double get demandVa => qualifyingVa * factor + fullDemandVa;
}

/// Single-phase service/feeder household electric dryer group, 220.54.
/// Does not include gas dryers or determine branch-circuit protection/neutral.
class DwellingDryerLoad2023 {
  DwellingDryerLoad2023(Iterable<DwellingAppliance> dryers)
      : entries = List.unmodifiable(dryers) {
    if (!baseVa.isFinite || count < 0) {
      throw ArgumentError('Dryer total is too large.');
    }
  }
  final List<DwellingAppliance> entries;
  int get count => entries.fold(0, (sum, e) => sum + e.quantity);
  double get connectedVa => entries.fold(0.0, (sum, e) => sum + e.connectedVa);
  double get baseVa => entries.fold(
      0.0, (sum, e) => sum + math.max(5000, e.unitVa) * e.quantity);
  double get factor {
    if (count <= 4) return 1;
    if (count <= 11) {
      return const {
        5: .85,
        6: .75,
        7: .65,
        8: .60,
        9: .55,
        10: .50,
        11: .47
      }[count]!;
    }
    if (count <= 23) return (.47 - (count - 11) * .01);
    if (count <= 42) return (.35 - (count - 23) * .005);
    return .25;
  }

  double get demandVa => baseVa * factor;
}

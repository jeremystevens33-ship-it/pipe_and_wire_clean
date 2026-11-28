import 'dart:math' as math;
import 'dwelling_load_math.dart';

enum HvacUse { heating, cooling, both }

enum HvacEquipmentKind {
  electricHeat,
  airConditioner,
  heatPump,
  auxiliaryHeat,
  blower
}

extension HvacUseLabel on HvacUse {
  String get label => switch (this) {
        HvacUse.heating => 'Heating',
        HvacUse.cooling => 'Cooling',
        HvacUse.both => 'Both modes',
      };
}

extension HvacEquipmentLabel on HvacEquipmentKind {
  String get label => switch (this) {
        HvacEquipmentKind.electricHeat => 'Electric space heat',
        HvacEquipmentKind.airConditioner => 'Air conditioner',
        HvacEquipmentKind.heatPump => 'Heat pump',
        HvacEquipmentKind.auxiliaryHeat => 'Backup electric heat / heat strips',
        HvacEquipmentKind.blower => 'Indoor blower / air handler',
      };
  String get description => switch (this) {
        HvacEquipmentKind.electricHeat =>
          'Separate electric heaters, such as baseboard or wall heaters. Enter their total electrical input.',
        HvacEquipmentKind.airConditioner =>
          'Cooling only. Enter the complete A/C unit rating, including its compressor and fan.',
        HvacEquipmentKind.heatPump =>
          'One system heats and cools. Enter the complete heat-pump rating once. Use separate mode entries if its electrical ratings differ.',
        HvacEquipmentKind.auxiliaryHeat =>
          'Extra electric heat strips, often inside the air handler. They can run with the heat pump. Add only if rated separately.',
        HvacEquipmentKind.blower =>
          'The indoor fan that moves air through the ducts. Add only a separately rated fan not already included in your system entry.',
      };
  HvacUse get defaultUse => switch (this) {
        HvacEquipmentKind.electricHeat ||
        HvacEquipmentKind.auxiliaryHeat =>
          HvacUse.heating,
        HvacEquipmentKind.airConditioner => HvacUse.cooling,
        _ => HvacUse.both,
      };
  bool get resistive =>
      this == HvacEquipmentKind.electricHeat ||
      this == HvacEquipmentKind.auxiliaryHeat;
  double get practiceVa => switch (this) {
        HvacEquipmentKind.electricHeat => 5000,
        HvacEquipmentKind.airConditioner => 4000,
        HvacEquipmentKind.heatPump => 3600,
        HvacEquipmentKind.auxiliaryHeat => 10000,
        HvacEquipmentKind.blower => 500,
      };
}

class DwellingHvacEntry {
  const DwellingHvacEntry(
      {required this.kind, required this.use, required this.load});
  final HvacEquipmentKind kind;
  final HvacUse use;
  final DwellingAppliance load;
  Map<String, dynamic> toJson() =>
      {'kind': kind.name, 'use': use.name, 'load': load.toJson()};
  factory DwellingHvacEntry.fromJson(Map<String, dynamic> data) =>
      DwellingHvacEntry(
          kind: HvacEquipmentKind.values.byName(data['kind'] as String),
          use: HvacUse.values.byName(data['use'] as String),
          load: DwellingAppliance.fromJson(
              Map<String, dynamic>.from(data['load'] as Map)));
}

/// 2023 standard-method HVAC connected-load scenarios BEFORE motor allowances.
/// This is not the completed 220.50/220.60 motor-inclusive service demand.
class DwellingHvacBase2023 {
  DwellingHvacBase2023(Iterable<DwellingHvacEntry> entries,
      {this.noncoincidentConfirmed = false})
      : entries = List.unmodifiable(entries) {
    if (!connectedVa.isFinite) {
      throw ArgumentError('HVAC total is too large.');
    }
  }
  final List<DwellingHvacEntry> entries;
  final bool noncoincidentConfirmed;
  double _sum(HvacUse use) => entries
      .where((e) => e.use == use)
      .fold(0.0, (sum, e) => sum + e.load.connectedVa);
  double get sharedVa => _sum(HvacUse.both);
  double get heatingOnlyVa => _sum(HvacUse.heating);
  double get coolingOnlyVa => _sum(HvacUse.cooling);
  double get connectedVa => sharedVa + heatingOnlyVa + coolingOnlyVa;
  double get heatingScenarioVa => sharedVa + heatingOnlyVa;
  double get coolingScenarioVa => sharedVa + coolingOnlyVa;
  double get baseVa => noncoincidentConfirmed
      ? math.max(heatingScenarioVa, coolingScenarioVa)
      : connectedVa;
  bool get motorReviewPending => entries.any((e) => !e.kind.resistive);
  String get method => noncoincidentConfirmed
      ? 'Larger operating-mode base • noncoincident operation confirmed'
      : 'All entered equipment counted together • no noncoincident reduction';
}

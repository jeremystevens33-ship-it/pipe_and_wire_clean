import 'dart:convert';
import 'dwelling_load_math.dart';
import 'dwelling_cooking_math.dart';
import 'dwelling_hvac_math.dart';
import 'dwelling_neutral_math.dart';
import 'dwelling_panel_seed.dart';
import 'panel_schedule_math.dart';

/// One proposed circuit allocation feeds both the service-neutral calculation
/// and the panel. Equipment neutral use is explicit; it is never inferred from VA.
class DwellingConnectionPlan {
  DwellingConnectionPlan(
      {required DwellingGeneralLoad2023 general,
      required List<DwellingAppliance> appliances,
      required List<DwellingAppliance> dryers,
      required List<DwellingCookingAppliance> cooking,
      required List<DwellingHvacEntry> hvac,
      PanelSchedule? panel})
      : panel = panel ??
            PanelSchedule(
                    circuits: dwellingPanelSeeds(
                        general: general,
                        appliances: appliances,
                        dryers: dryers,
                        cooking: cooking,
                        hvac: hvac))
                .autoBalance();
  final PanelSchedule panel;

  List<PanelCircuit> circuits(String prefix) => panel.circuits
      .where((c) =>
          c.id == prefix ||
          c.id.startsWith('$prefix-unit-') ||
          c.id.startsWith('$prefix-part-'))
      .toList();

  double? fraction(Iterable<PanelCircuit> rows, double expectedVa) {
    final items = rows.toList();
    if (items.isEmpty || items.any((c) => c.slot == null || c.voltage != 120)) {
      return null;
    }
    final total = items.fold(0.0, (sum, c) => sum + c.va);
    if ((total - expectedVa).abs() > .01 || total <= 0) return null;
    final line1 = items
        .where((c) => panelLine(c.slot!) == 1)
        .fold(0.0, (sum, c) => sum + c.va);
    return line1 / total;
  }

  double? generalFraction(DwellingGeneralLoad2023 general) => fraction(
      panel.circuits.where((c) =>
          c.id.startsWith('dwelling-general-') ||
          c.id.startsWith('small-appliance-') ||
          c.id.startsWith('laundry-')),
      general.connectedVa);
  double? equipmentFraction(String prefix, DwellingAppliance load) =>
      fraction(circuits(prefix), load.connectedVa);

  NeutralConnection equipment(DwellingAppliance load, String prefix,
      {bool cookingOrDryer = false}) {
    final v = load.nameplate?.volts;
    if (v == 115 || v == 120) {
      return equipmentFraction(prefix, load) == null
          ? NeutralConnection.unknown
          : NeutralConnection.planned;
    }
    if (v != 230 && v != 240) return NeutralConnection.unknown;
    return switch (load.neutralUse) {
      EquipmentNeutral.none => NeutralConnection.lineToLine,
      EquipmentNeutral.mixed => cookingOrDryer
          ? NeutralConnection.cookingDryer
          : NeutralConnection.mixedConservative,
      EquipmentNeutral.unknown => NeutralConnection.unknown,
    };
  }

  NeutralConnection group(List<DwellingAppliance> loads, String prefix) {
    if (loads.isEmpty) return NeutralConnection.unknown;
    final values = [
      for (var i = 0; i < loads.length; i++)
        equipment(loads[i], '$prefix-$i', cookingOrDryer: true)
    ];
    if (values.any((v) => v == NeutralConnection.unknown)) {
      return NeutralConnection.unknown;
    }
    if (values.every((v) => v == NeutralConnection.lineToLine)) {
      return NeutralConnection.lineToLine;
    }
    if (values.every((v) => v == NeutralConnection.cookingDryer)) {
      return NeutralConnection.cookingDryer;
    }
    if (values.every((v) => v == NeutralConnection.planned)) {
      return NeutralConnection.planned;
    }
    // Mixed connection categories within an aggregated table group are retained
    // at full neutral demand rather than applying an unsupported reduction.
    return NeutralConnection.mixedConservative;
  }

  double? groupFraction(List<DwellingAppliance> loads, String prefix) =>
      fraction(
          [for (var i = 0; i < loads.length; i++) ...circuits('$prefix-$i')],
          loads.fold(0.0, (sum, e) => sum + e.connectedVa));
}

/// Reconstruct the seed baseline for old panel saves that predate source snapshots.
List<PanelCircuit>? panelSeedsFromFingerprint(String fingerprint) {
  try {
    final j = jsonDecode(fingerprint) as List;
    return dwellingPanelSeeds(
        general: DwellingGeneralLoad2023(
            areaSquareFeet: double.parse(j[0] as String),
            smallApplianceCircuits: int.parse(j[1] as String),
            laundryCircuits: int.parse(j[2] as String)),
        appliances: [
          for (final e in j[4] as List)
            DwellingAppliance.fromJson(Map<String, dynamic>.from(e as Map))
        ],
        dryers: [
          for (final e in j[5] as List)
            DwellingAppliance.fromJson(Map<String, dynamic>.from(e as Map))
        ],
        cooking: [
          for (final e in j[6] as List)
            DwellingCookingAppliance.fromJson(
                Map<String, dynamic>.from(e as Map))
        ],
        hvac: [
          for (final e in j[7] as List)
            DwellingHvacEntry.fromJson(Map<String, dynamic>.from(e as Map))
        ]);
  } catch (_) {
    return null;
  }
}

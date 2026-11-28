import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/dwelling_connection_plan.dart';
import 'package:pipe_and_wire_clean/dwelling_load_math.dart';
import 'package:pipe_and_wire_clean/dwelling_neutral_math.dart';
import 'package:pipe_and_wire_clean/dwelling_hvac_math.dart';
import 'package:pipe_and_wire_clean/panel_schedule_math.dart';
import 'package:pipe_and_wire_clean/panel_schedule_refresh.dart';

void main() {
  test(
      'missing panel voltage is repaired from matching saved equipment despite source-snapshot drift',
      () {
    final source = PanelCircuit(
        id: 'fixed-0',
        name: 'Dishwasher',
        va: 1200,
        voltage: 120,
        equipmentVolts: 120,
        assumed: true);
    final old = PanelSchedule(circuits: [
      PanelCircuit(id: 'fixed-0', name: 'Dishwasher', va: 1200, breaker: 20)
    ]);
    final refreshed = refreshPanelSource(old, [source], [source]);
    expect(refreshed.circuits.single.voltage, 120);
    expect(refreshed.circuits.single.breaker, 20);
    expect(refreshed.pendingCount, 0);
    final custom = PanelSchedule(circuits: [
      PanelCircuit(id: 'fixed-0', name: 'Custom circuit', va: 1800)
    ]);
    expect(
        refreshPanelSource(custom, [source], [source]).circuits.single.voltage,
        isNull);
  });
  test('unchanged worksheet reopening retains a deliberately arranged panel',
      () {
    final saved = PanelSchedule(circuits: [
      PanelCircuit(
          id: 'a', name: 'A', va: 1200, voltage: 120, slot: 1, locked: true),
      PanelCircuit(id: 'b', name: 'B', va: 1200, voltage: 120, slot: 2),
      PanelCircuit(id: 'c', name: 'C', va: 600, voltage: 120, slot: 5),
    ]);
    final baseline = saved.circuits.map((c) => c.placed(null)).toList();
    final reopened = refreshPanelSource(saved, baseline, baseline);
    expect(reopened.circuits.map((c) => c.slot), [1, 2, 5]);
    expect(reopened.lineVa(1), 3000);
    expect(reopened.lineVa(2), 0);
  });
  DwellingAppliance equipment(double volts, EquipmentNeutral use) =>
      DwellingAppliance(
          name: 'Unit',
          unitVa: 1200,
          neutralUse: use,
          nameplate: ApplianceNameplate(
              basis: ApplianceRatingBasis.va, value: 1200, volts: volts));
  test('neutral connection uses saved wiring, not a guess from 240 volts', () {
    final loads = [
      equipment(240, EquipmentNeutral.none),
      equipment(240, EquipmentNeutral.mixed),
      equipment(240, EquipmentNeutral.unknown),
      equipment(120, EquipmentNeutral.unknown)
    ];
    final p = DwellingConnectionPlan(
        general: DwellingGeneralLoad2023(areaSquareFeet: 2500),
        appliances: loads,
        dryers: [],
        cooking: [],
        hvac: []);
    expect(p.equipment(loads[0], 'fixed-0'), NeutralConnection.lineToLine);
    expect(
        p.equipment(loads[1], 'fixed-1'), NeutralConnection.mixedConservative);
    expect(p.equipment(loads[2], 'fixed-2'), NeutralConnection.unknown);
    expect(p.equipment(loads[3], 'fixed-3'), NeutralConnection.planned);
    expect(p.panel.pendingCount, 0);
    expect(DwellingAppliance.fromJson(loads[0].toJson()).neutralUse,
        EquipmentNeutral.none);
  });
  test('planned imbalance and largest motor allowance preserve per-line demand',
      () {
    final n = DwellingNeutral2023(loads: const [
      DwellingNeutralLoad(
          key: 'general',
          label: 'General',
          va: 6000,
          plannedLine1Fraction: .6,
          allowDistributed: true),
      DwellingNeutralLoad(key: 'heater', label: 'Heater', va: 4800),
    ], connections: const {
      'general': NeutralConnection.planned,
      'heater': NeutralConnection.lineToLine
    });
    expect(n.line1Amps, 50);
    expect(n.line2Amps, 40);
    expect(n.amps, 30);
    expect(n.neutralContribution(n.loads.last), 0);
    final balanced = DwellingNeutral2023(loads: const [
      DwellingNeutralLoad(
          key: 'g', label: 'G', va: 6000, plannedLine1Fraction: .5)
    ], connections: const {
      'g': NeutralConnection.planned
    });
    expect(balanced.amps,
        25); // A balanced proposed panel never means zero neutral.
  });
  test('panel refresh fills old missing facts and preserves edits and locks',
      () {
    final baseline = [
      PanelCircuit(id: 'fixed-0', name: 'Microwave', va: 1500),
      PanelCircuit(id: 'fixed-1', name: 'Dishwasher', va: 1200, voltage: 120)
    ];
    final saved = PanelSchedule(circuits: [
      baseline[0],
      PanelCircuit(
          id: 'fixed-1',
          name: 'Dishwasher',
          va: 1200,
          voltage: 120,
          breaker: 20,
          slot: 7,
          locked: true),
      PanelCircuit(id: 'manual', name: 'Shop', va: 1000, voltage: 120)
    ]);
    final updated = refreshPanelSource(saved, baseline, [
      PanelCircuit(id: 'fixed-0', name: 'Microwave', va: 1500, voltage: 120),
      baseline[1],
      PanelCircuit(id: 'hvac-0', name: 'Heat pump', va: 6000, voltage: 240)
    ]);
    expect(updated.pendingCount, 0);
    expect(updated.circuits.firstWhere((c) => c.id == 'fixed-1').slot, 7);
    expect(updated.circuits.firstWhere((c) => c.id == 'fixed-1').breaker, 20);
    expect(updated.circuits.any((c) => c.id == 'manual'), isTrue);
    expect(updated.circuits.any((c) => c.id == 'hvac-0'), isTrue);
    final edited = refreshPanelSource(
        PanelSchedule(circuits: [
          PanelCircuit(
              id: 'fixed-0',
              name: 'Custom microwave circuit',
              va: 1800,
              voltage: 120)
        ]),
        baseline,
        [
          PanelCircuit(id: 'fixed-0', name: 'Microwave', va: 1600, voltage: 120)
        ]);
    expect(edited.circuits.single.va, 1800);
  });
  test('legacy imports gain saved voltage and individual general circuits', () {
    final old = PanelSchedule(circuits: [
      PanelCircuit(
          id: 'dwelling-general',
          name: 'General lighting',
          va: 3000,
          assumed: true),
      PanelCircuit(id: 'fixed-0', name: 'Dishwasher', va: 1200, assumed: true),
    ]);
    final baseline = [
      PanelCircuit(
          id: 'dwelling-general-0',
          name: 'General 1',
          va: 1500,
          voltage: 120,
          assumed: true),
      PanelCircuit(
          id: 'dwelling-general-1',
          name: 'General 2',
          va: 1500,
          voltage: 120,
          assumed: true),
      PanelCircuit(
          id: 'fixed-0',
          name: 'Dishwasher',
          va: 1200,
          voltage: 120,
          equipmentVolts: 120,
          assumed: true),
    ];
    final refreshed = refreshPanelSource(old, baseline, baseline, legacy: true);
    expect(refreshed.circuits.length, 3);
    expect(refreshed.pendingCount, 0);
    expect(refreshed.lineVa(1) + refreshed.lineVa(2), 4200);
  });
  test('source deletions remove untouched rows but preserve custom circuits',
      () {
    final baseline = [
      PanelCircuit(id: 'fixed-0', name: 'Old load', va: 1000, voltage: 120)
    ];
    final updated = refreshPanelSource(
        PanelSchedule(circuits: [
          ...baseline,
          PanelCircuit(
              id: 'custom', name: 'Custom load', va: 1000, voltage: 120)
        ]),
        baseline,
        []);
    expect(updated.circuits.single.id, 'custom');
  });
  test('largest motor increment is not halved for units planned on both legs',
      () {
    final n = DwellingNeutral2023(loads: const [
      DwellingNeutralLoad(
          key: 'units',
          label: 'Two 120 V appliances',
          va: 2400,
          plannedLine1Fraction: .5)
    ], connections: const {
      'units': NeutralConnection.planned
    }, motors: const [
      DwellingNeutralMotor(
          sourceKey: 'units', va: 600, volts: 120, use: HvacUse.both)
    ]);
    expect(n.line1Amps, 11.25);
    expect(n.line2Amps, 11.25);
    expect(n.amps, 11.25);
  });
}

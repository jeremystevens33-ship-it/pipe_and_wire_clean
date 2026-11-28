import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/panel_schedule_math.dart';
import 'package:pipe_and_wire_clean/dwelling_panel_seed.dart';
import 'package:pipe_and_wire_clean/dwelling_load_math.dart';
import 'package:pipe_and_wire_clean/dwelling_cooking_math.dart';

void main() {
  test(
      'manual moves update leg totals, preserve other circuits and keep their position',
      () {
    final original = PanelSchedule(spaces: 12, circuits: [
      PanelCircuit(id: 'one', name: 'One', va: 1200, voltage: 120, slot: 1),
      PanelCircuit(id: 'two', name: 'Two', va: 4800, voltage: 240, slot: 2),
      PanelCircuit(
          id: 'three',
          name: 'Three',
          va: 600,
          voltage: 120,
          slot: 3,
          locked: true),
    ]);
    final moved = original.moveCircuit('one', 7);
    expect(moved.lineVa(1), 2400);
    expect(moved.lineVa(2), 4200);
    expect(moved.at(7)!.locked, isTrue);
    expect(moved.at(2)!.id, 'two');
    expect(moved.at(3)!.id, 'three');
    expect(
        moved.autoBalance().circuits.firstWhere((c) => c.id == 'one').slot, 7);
    expect(original.at(1)!.id, 'one');
  });
  test(
      'two-pole moves displace occupied spaces atomically and reject invalid positions',
      () {
    final original = PanelSchedule(spaces: 12, circuits: [
      PanelCircuit(id: 'pair', name: 'Pair', va: 4800, voltage: 240, slot: 2),
      PanelCircuit(
          id: 'occupied', name: 'Occupied', va: 1200, voltage: 120, slot: 6),
      PanelCircuit(id: 'unknown', name: 'Unknown', va: 1000),
    ]);
    expect(original.canMove('pair', 4), isTrue);
    expect(original.canMove('pair', 12), isFalse);
    expect(original.canMove('pair', 0), isFalse);
    expect(original.canMove('unknown', 1), isFalse);
    expect(original.canMove('absent', 1), isFalse);
    final displaced = original.moveCircuit('pair', 4);
    expect(displaced.at(4)!.id, 'pair');
    expect(displaced.at(6)!.id, 'pair');
    expect(displaced.at(2)!.id, 'occupied');
    final moved = original.moveCircuit('pair', 8);
    expect(moved.at(8)!.id, 'pair');
    expect(moved.at(10)!.id, 'pair');
    expect(moved.at(2), isNull);
    expect(moved.at(4), isNull);
    expect(moved.lineVa(1) + moved.lineVa(2), 6000);
  });
  test('occupied singles swap and an empty space can move to the bottom', () {
    final original = PanelSchedule(spaces: 12, circuits: [
      PanelCircuit(id: 'a', name: 'A', va: 1200, voltage: 120, slot: 1),
      PanelCircuit(
          id: 'b', name: 'B', va: 600, voltage: 120, slot: 3, locked: true),
      PanelCircuit(id: 'c', name: 'C', va: 900, voltage: 120, slot: 12),
    ]);
    final swapped = original.moveCircuit('a', 3);
    expect(swapped.at(1)!.id, 'b');
    expect(swapped.at(3)!.id, 'a');
    expect(swapped.lineVa(1), 600);
    expect(swapped.lineVa(2), 2100);
    final gap = swapped.moveEmptySpace(2, 12);
    expect(gap.at(12), isNull);
    expect(gap.at(2)!.id, 'c');
    expect(gap.placedCount, 3);
    expect(gap.canMoveEmptySpace(1, 5), isFalse);
    expect(gap.canMoveEmptySpace(2, 0), isFalse);
  });
  test('mixed pole displacement preserves all loads even in a full panel', () {
    final original = PanelSchedule(spaces: 12, circuits: [
      PanelCircuit(id: 'pair', name: 'Pair', va: 4800, voltage: 240, slot: 2),
      for (final p in [1, 3, 5, 6, 7, 8, 9, 10, 11, 12])
        PanelCircuit(
            id: 's$p', name: 'Single $p', va: 120, voltage: 120, slot: p),
    ]);
    final moved = original.moveCircuit('s1', 4);
    expect(moved.at(4)!.id, 's1');
    expect(moved.placedCount, original.placedCount);
    expect(
        moved.circuits.firstWhere((c) => c.id == 'pair').positions.length, 2);
    expect(moved.lineVa(1) + moved.lineVa(2), 6000);
  });
  test(
      'all valid rearrangements preserve identities, loads and paired positions',
      () {
    final original = PanelSchedule(spaces: 12, circuits: [
      PanelCircuit(id: 'p', name: 'Pair', va: 4800, voltage: 240, slot: 2),
      PanelCircuit(id: 'q', name: 'Pair Q', va: 2400, voltage: 240, slot: 5),
      for (final p in [1, 6, 9, 12])
        PanelCircuit(
            id: 's$p', name: 'Single $p', va: 120, voltage: 120, slot: p),
    ]);
    void check(PanelSchedule next) {
      expect(next.placedCount, original.placedCount);
      expect(next.lineVa(1) + next.lineVa(2), 7680);
      expect(
          next.circuits.map((c) => c.id), original.circuits.map((c) => c.id));
      expect(next.circuits.expand((c) => c.positions).toSet().length, 8);
      for (final c in next.circuits.where((c) => c.poles == 2)) {
        expect(c.positions.last - c.positions.first, 2);
      }
    }

    for (var to = 1; to <= 12; to++) {
      for (final c in original.circuits) {
        if (original.canMove(c.id, to)) check(original.moveCircuit(c.id, to));
      }
      for (final from in [3, 8, 10, 11]) {
        if (original.canMoveEmptySpace(from, to)) {
          final next = original.moveEmptySpace(from, to);
          check(next);
          expect(next.at(to), isNull);
        }
      }
    }
  });
  test('230 V equipment keeps its rated current on a nominal 240 V circuit',
      () {
    final circuit = PanelCircuit(
        id: 'heat-pump',
        name: 'Heat pump',
        va: 6532,
        voltage: 240,
        equipmentVolts: 230);
    final placed = PanelCircuit.fromJson(circuit.placed(1).toJson());
    expect(placed.amps, closeTo(28.4, 1e-10));
    expect(placed.voltage, 240);
    expect(placed.equipmentVolts, 230);
    expect(PanelSchedule(circuits: [placed]).lineVa(1), 3266);
  });
  test('nameplate voltage and proposed microwave circuit carry into the panel',
      () {
    final seeds = dwellingPanelSeeds(
        general: DwellingGeneralLoad2023(areaSquareFeet: 2500),
        appliances: [
          DwellingAppliance(
              name: 'Built-in microwave',
              unitVa: 1500,
              nameplate: ApplianceNameplate(
                  basis: ApplianceRatingBasis.va, value: 1500, volts: 120))
        ],
        dryers: [],
        cooking: [],
        hvac: []);
    final microwave = seeds.firstWhere((c) => c.name == 'Built-in microwave');
    expect(microwave.voltage, 120);
    expect(microwave.amps, 12.5);
    expect(microwave.breaker, 20);
    expect(microwave.breakerSuggested, isTrue);
    final restored = PanelCircuit.fromJson(microwave.placed(1).toJson());
    expect(restored.breakerSuggested, isTrue);
    expect(restored.amps, 12.5);
  });
  PanelCircuit circuit(String id, double va, int? slot,
          {int? volts = 120, bool locked = false, double? watts}) =>
      PanelCircuit(
          id: id,
          name: id,
          va: va,
          slot: slot,
          voltage: volts,
          locked: locked,
          watts: watts);
  test('conventional rows alternate lines across both panel columns', () {
    expect(
        [for (var p = 1; p <= 8; p++) panelLine(p)], [1, 1, 2, 2, 1, 1, 2, 2]);
    expect(circuit('heater', 4500, 2, volts: 240).positions, [2, 4]);
  });
  test('240 V uses both lines and 120 V stays on its assigned line', () {
    final panel = PanelSchedule(circuits: [
      circuit('heater', 4500, 1, volts: 240, watts: 4500),
      circuit('plugs', 1200, 5, watts: 1200)
    ]);
    expect(panel.lineVa(1), 3450);
    expect(panel.lineVa(2), 2250);
    expect(panel.lineVa(2) / 120, 18.75);
    expect(panel.knownWatts(1), 3450);
    expect(panel.at(3)!.id, 'heater');
  });
  test(
      'example improves balance without changing circuit loads or breaker ratings',
      () {
    final panel = PanelSchedule(circuits: panelPracticeCircuits());
    final next = panel.autoBalance();
    expect(panel.differenceVa, 4800);
    expect(next.differenceVa, 600);
    expect(next.lineVa(1) + next.lineVa(2), 9300);
    expect(next.knownWatts(1) + next.knownWatts(2), 9300);
    expect(
        panel.circuits
            .where((c) => c.name.startsWith('Small-appliance'))
            .length,
        2);
    expect(next.pendingCount, 0);
    for (var i = 0; i < panel.circuits.length; i++) {
      expect(next.circuits[i].id, panel.circuits[i].id);
      expect(next.circuits[i].va, panel.circuits[i].va);
      expect(next.circuits[i].breaker, panel.circuits[i].breaker);
      final c = next.circuits[i];
      if (c.poles == 2) {
        expect(c.positions.last - c.positions.first, 2);
        expect(
            panelLine(c.positions.first), isNot(panelLine(c.positions.last)));
      }
    }
  });
  test('locked positions survive balancing and unreviewed voltage is excluded',
      () {
    final next = PanelSchedule(circuits: [
      circuit('locked', 3000, 1, locked: true),
      circuit('move', 2400, 2),
      circuit('unknown', 900, null, volts: null)
    ]).autoBalance();
    expect(next.circuits.first.slot, 1);
    expect(next.circuits.first.locked, isTrue);
    expect(panelLine(next.circuits[1].slot!), 2);
    expect(next.circuits.last.slot, isNull);
    expect(next.pendingCount, 1);
    expect(next.unassignedVa, 900);
    expect(next.lineVa(1) + next.lineVa(2), 5400);
  });
  test(
      'capacity overflow stays unassigned and never overlaps a two-pole circuit',
      () {
    final panel = PanelSchedule(spaces: 12, circuits: [
      for (var i = 0; i < 7; i++) circuit('two-$i', 2400, null, volts: 240),
      circuit('single', 100, null)
    ]).autoBalance();
    expect(panel.placedCount, 6);
    expect(panel.pendingCount, 2);
    final positions = panel.circuits.expand((c) => c.positions).toList();
    expect(positions.toSet().length, positions.length);
    expect(positions.length, 12);
  });
  test(
      'a new two-pole load never bumps an existing placed circuit into unassigned',
      () {
    final original = PanelSchedule(spaces: 12, circuits: [
      for (var p = 1; p <= 11; p++) circuit('existing-$p', 100, p),
      circuit('new-two-pole', 1200, null, volts: 240)
    ]);
    final next = original.autoBalance();
    for (final c in original.circuits.where((c) => c.slot != null)) {
      expect(next.circuits.firstWhere((n) => n.id == c.id).slot, isNotNull);
    }
    expect(next.circuits.last.slot, isNull);
  });
  test('VA-only inputs are not silently labeled as watts', () {
    final panel = PanelSchedule(circuits: [
      circuit('known', 1200, 1, watts: 1000),
      circuit('VA only', 600, 3)
    ]);
    expect(panel.vaOnlyCount, 1);
    expect(panel.knownWatts(1), 1000);
    expect(panel.knownWatts(2), 0);
    expect(panel.lineVa(2), 600);
  });
  test(
      'balancing preserves all loads and never worsens a fully assigned layout',
      () {
    final random = Random(17);
    for (var iteration = 0; iteration < 60; iteration++) {
      final original = PanelSchedule(spaces: 12, circuits: [
        for (var i = 0; i < 12; i++)
          circuit('load-$i', (random.nextInt(2500) + 100).toDouble(), i + 1,
              locked: i % 5 == 0)
      ]);
      final next = original.autoBalance();
      expect(
          next.differenceVa, lessThanOrEqualTo(original.differenceVa + 1e-8));
      expect(next.placedCount, 12);
      expect(next.lineVa(1) + next.lineVa(2),
          original.lineVa(1) + original.lineVa(2));
      for (final locked in original.circuits.where((c) => c.locked)) {
        expect(next.circuits.firstWhere((c) => c.id == locked.id).slot,
            locked.slot);
      }
    }
  });
  test(
      'invalid positions, duplicates and impossible power values fail explicitly',
      () {
    expect(
        () => PanelSchedule(
            circuits: [circuit('x', 1200, 1), circuit('y', 1200, 1)]),
        throwsArgumentError);
    expect(
        () => PanelSchedule(
            circuits: [circuit('x', 1200, 1), circuit('x', 1200, 2)]),
        throwsArgumentError);
    expect(() => PanelSchedule(circuits: [circuit('x', 1200, 40, volts: 240)]),
        throwsArgumentError);
    expect(() => circuit('x', 1200, null, locked: true), throwsArgumentError);
    expect(() => circuit('x', 1200, null, volts: 208), throwsArgumentError);
    expect(() => circuit('x', 1200, 1, watts: 1300), throwsArgumentError);
    for (final va in [0.0, -1.0, double.nan, double.infinity]) {
      expect(() => circuit('x', va, null), throwsArgumentError);
    }
  });
  test('circuit serialization preserves position, lock, units and provenance',
      () {
    final c = PanelCircuit(
        id: 'actual',
        name: 'Kitchen west receptacles',
        va: 1500,
        watts: 1200,
        voltage: 120,
        breaker: 20,
        slot: 7,
        locked: true,
        assumed: true,
        note: 'Known PF');
    expect(PanelCircuit.fromJson(c.toJson()).toJson(), c.toJson());
  });
  test('dwelling draft imports connected ratings, not service demand factors',
      () {
    final result = dwellingPanelSeeds(
        general: DwellingGeneralLoad2023(areaSquareFeet: 1500),
        appliances: [
          DwellingAppliance(
              name: 'Dishwasher group',
              unitVa: 1500,
              quantity: 2,
              qualifies: true)
        ],
        dryers: [
          DwellingAppliance(name: 'Dryer', unitVa: 4000)
        ],
        cooking: [
          DwellingCookingAppliance(
              kind: CookingEquipmentKind.range,
              load: DwellingAppliance(name: 'Range', unitVa: 12000))
        ],
        hvac: []);
    expect(result.first.va, 1500);
    expect(result.first.voltage, 120);
    expect(result.where((c) => c.id.startsWith('small-appliance')).length, 2);
    final units =
        result.where((c) => c.id.startsWith('fixed-0-unit-')).toList();
    expect(units.length, 2);
    expect(units.fold(0.0, (sum, c) => sum + c.va), 3000);
    expect(units.every((c) => c.voltage == null), isTrue);
    expect(result.firstWhere((c) => c.id == 'dryer-0').va, 4000);
    expect(result.firstWhere((c) => c.id == 'cooking-0').va, 12000);
    expect(result.every((c) => c.assumed && c.slot == null), isTrue);
  });
}

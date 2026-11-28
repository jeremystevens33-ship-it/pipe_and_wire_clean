import 'dart:math' as math;

const panelSpaceOptions = [12, 20, 24, 30, 40, 42, 60];
const panelBreakerOptions = [
  15,
  20,
  25,
  30,
  35,
  40,
  45,
  50,
  60,
  70,
  80,
  90,
  100,
  110,
  125
];

/// Conventional full-size two-column single-phase layout: 1/2=L1, 3/4=L2.
/// Tandems, shared-neutral circuits and manufacturer-specific layouts excluded.
int panelLine(int slot) {
  if (slot < 1) throw ArgumentError('Invalid circuit position.');
  return ((slot - 1) ~/ 2).isEven ? 1 : 2;
}

class PanelCircuit {
  PanelCircuit(
      {required this.id,
      required this.name,
      required this.va,
      this.watts,
      this.voltage,
      this.equipmentVolts,
      this.breaker,
      this.breakerSuggested = false,
      this.slot,
      this.locked = false,
      this.assumed = false,
      this.note = ''}) {
    if (id.isEmpty ||
        name.trim().isEmpty ||
        !va.isFinite ||
        va <= 0 ||
        (watts != null &&
            (!watts!.isFinite ||
                watts! < 0 ||
                watts! > va + math.max(1e-8, va * 1e-10))) ||
        (voltage != null && voltage != 120 && voltage != 240) ||
        (equipmentVolts != null &&
            (!equipmentVolts!.isFinite || equipmentVolts! <= 0)) ||
        (breaker != null && !panelBreakerOptions.contains(breaker)) ||
        (slot != null && (slot! < 1 || voltage == null)) ||
        (locked && slot == null)) {
      throw ArgumentError('Invalid panel circuit.');
    }
  }
  final String id, name, note;
  final double va;
  final double? watts;
  final int? voltage, breaker, slot;
  final double? equipmentVolts;
  final bool locked, assumed;
  final bool breakerSuggested;
  int get poles => voltage == 240 ? 2 : 1;
  List<int> get positions =>
      slot == null ? [] : [slot!, if (poles == 2) slot! + 2];
  double get amps => va / (equipmentVolts ?? voltage ?? 120);
  PanelCircuit placed(int? position, {bool? lock}) => PanelCircuit(
      id: id,
      name: name,
      va: va,
      watts: watts,
      voltage: voltage,
      equipmentVolts: equipmentVolts,
      breaker: breaker,
      breakerSuggested: breakerSuggested,
      slot: position,
      locked: position == null ? false : lock ?? locked,
      assumed: assumed,
      note: note);
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'va': va,
        'watts': watts,
        'voltage': voltage,
        'equipmentVolts': equipmentVolts,
        'breaker': breaker,
        'breakerSuggested': breakerSuggested,
        'slot': slot,
        'locked': locked,
        'assumed': assumed,
        'note': note
      };
  factory PanelCircuit.fromJson(Map<String, dynamic> j) => PanelCircuit(
      id: j['id'] as String,
      name: j['name'] as String,
      va: (j['va'] as num).toDouble(),
      watts: (j['watts'] as num?)?.toDouble(),
      voltage: j['voltage'] as int?,
      equipmentVolts: (j['equipmentVolts'] as num?)?.toDouble(),
      breaker: j['breaker'] as int?,
      breakerSuggested: j['breakerSuggested'] as bool? ?? false,
      slot: j['slot'] as int?,
      locked: j['locked'] as bool,
      assumed: j['assumed'] as bool,
      note: j['note'] as String);
}

class PanelSchedule {
  PanelSchedule({required Iterable<PanelCircuit> circuits, this.spaces = 40})
      : circuits = List.unmodifiable(circuits) {
    if (!panelSpaceOptions.contains(spaces)) {
      throw ArgumentError('Unsupported panel size.');
    }
    final ids = <String>{}, occupied = <int>{};
    for (final c in this.circuits) {
      if (!ids.add(c.id)) throw ArgumentError('Duplicate circuit.');
      for (final p in c.positions) {
        if (p > spaces || !occupied.add(p)) {
          throw ArgumentError('Overlapping or out-of-range breaker spaces.');
        }
      }
    }
    if (!this.circuits.fold(0.0, (s, c) => s + c.va).isFinite) {
      throw ArgumentError('Excessive load.');
    }
  }
  final List<PanelCircuit> circuits;
  final int spaces;
  double lineVa(int line) => circuits.where((c) => c.slot != null).fold(
      0.0,
      (sum, c) =>
          sum +
          (c.voltage == 240
              ? c.va / 2
              : panelLine(c.slot!) == line
                  ? c.va
                  : 0));
  double knownWatts(int line) => circuits.where((c) => c.slot != null).fold(
      0.0,
      (sum, c) =>
          sum +
          (c.voltage == 240
              ? (c.watts ?? 0) / 2
              : panelLine(c.slot!) == line
                  ? c.watts ?? 0
                  : 0));
  double get differenceVa => (lineVa(1) - lineVa(2)).abs();
  double get differenceAmps => differenceVa / 120;
  int get placedCount => circuits.where((c) => c.slot != null).length;
  int get pendingCount => circuits.length - placedCount;
  int get vaOnlyCount =>
      circuits.where((c) => c.slot != null && c.watts == null).length;
  int get missingBreakers => circuits.where((c) => c.breaker == null).length;
  double get unassignedVa =>
      circuits.where((c) => c.slot == null).fold(0.0, (s, c) => s + c.va);
  PanelCircuit? at(int slot) {
    for (final c in circuits) {
      if (c.positions.contains(slot)) return c;
    }
    return null;
  }

  /// Explicit rearrangement can displace locked circuits; automatic balancing
  /// still respects their locks. Never split a pair or leave a placed load out.
  PanelSchedule? _rearrange(String? id, int position, {int? emptyFrom}) {
    final matches = circuits.where((c) => c.id == id);
    final moving = matches.isEmpty ? null : matches.first;
    if (position < 1 ||
        position > spaces ||
        (id != null && (moving == null || moving.voltage == null)) ||
        (moving?.poles == 2 && position + 2 > spaces) ||
        (id == null &&
            (emptyFrom == null ||
                emptyFrom < 1 ||
                emptyFrom > spaces ||
                at(emptyFrom) != null))) {
      return null;
    }
    final reserved = {position, if (moving?.poles == 2) position + 2};
    final others = circuits.where((c) => c.id != id && c.slot != null).toList();
    final source = moving?.slot ?? emptyFrom;
    // First move only the circuits directly under the drop. If differently
    // sized breakers need more room, reflow the remaining circuits as a whole.
    for (var attempt = 0; attempt < 3; attempt++) {
      final placed = <String, PanelCircuit>{
        if (moving != null) moving.id: moving.placed(position, lock: true),
      };
      final occupied = {...reserved};
      final pending = <PanelCircuit>[];
      for (final c in others) {
        if (attempt == 0 && !c.positions.any(reserved.contains)) {
          placed[c.id] = c;
          occupied.addAll(c.positions);
        } else {
          pending.add(c);
        }
      }
      pending.sort((a, b) {
        final poles = b.poles.compareTo(a.poles);
        return poles != 0 ? poles : a.slot!.compareTo(b.slot!);
      });
      bool fits(PanelCircuit c, int p) =>
          p >= 1 &&
          p <= spaces &&
          !occupied.contains(p) &&
          (c.poles == 1 || (p + 2 <= spaces && !occupied.contains(p + 2)));
      for (final c in pending) {
        final candidates = <int>{
          if (attempt < 2 && source != null) source,
          if (attempt < 2) c.slot!,
          for (var p = 1; p <= spaces; p++) p,
        };
        final available = candidates.where((p) => fits(c, p));
        if (available.isEmpty) break;
        final p = available.first;
        placed[c.id] = c.placed(p, lock: p != c.slot ? true : c.locked);
        occupied.addAll(placed[c.id]!.positions);
      }
      if (placed.length == others.length + (moving == null ? 0 : 1)) {
        return PanelSchedule(spaces: spaces, circuits: [
          for (final c in circuits) placed[c.id] ?? c,
        ]);
      }
    }
    return null;
  }

  bool canMove(String id, int position) => _rearrange(id, position) != null;

  PanelSchedule moveCircuit(String id, int position) =>
      _rearrange(id, position) ??
      (throw ArgumentError('Not enough compatible panel spaces.'));

  bool canMoveEmptySpace(int from, int to) =>
      _rearrange(null, to, emptyFrom: from) != null;

  PanelSchedule moveEmptySpace(int from, int to) =>
      _rearrange(null, to, emptyFrom: from) ??
      (throw ArgumentError('Not enough compatible panel spaces.'));

  /// Largest-first placement plus improving single moves / pair swaps. It is a
  /// suggested balance, not a claim of a globally optimal partition. Never lose
  /// an already placed circuit or worsen a complete existing arrangement.
  PanelSchedule autoBalance() {
    final result = <PanelCircuit>[
      for (final c in circuits.where((c) => c.locked)) c
    ];
    Set<int> occupied() => result.expand((c) => c.positions).toSet();
    bool fits(PanelCircuit c, int p) =>
        p <= spaces &&
        !occupied().contains(p) &&
        (c.poles == 1 || (p + 2 <= spaces && !occupied().contains(p + 2)));
    final movable =
        circuits.where((c) => !c.locked && c.voltage != null).toList()
          ..sort((a, b) {
            final order = b.va.compareTo(a.va);
            return order != 0 ? order : a.id.compareTo(b.id);
          });
    for (final c in movable.where((c) => c.poles == 2)) {
      final slots = [
        for (var p = 1; p <= spaces; p++)
          if (fits(c, p)) p
      ];
      result.add(c.placed(slots.isEmpty ? null : slots.first));
    }
    for (final c in movable.where((c) => c.poles == 1)) {
      final partial = PanelSchedule(circuits: result, spaces: spaces);
      final preferred = partial.lineVa(1) <= partial.lineVa(2) ? 1 : 2;
      final slots = [
        for (var p = 1; p <= spaces; p++)
          if (fits(c, p)) p
      ];
      final wanted = slots.where((p) => panelLine(p) == preferred);
      result.add(c.placed(wanted.isNotEmpty
          ? wanted.first
          : slots.isNotEmpty
              ? slots.first
              : null));
    }
    result.addAll(circuits.where((c) => c.voltage == null));
    var best = PanelSchedule(circuits: result, spaces: spaces);
    for (var pass = 0; pass < spaces; pass++) {
      PanelSchedule? improvement;
      var difference = best.differenceVa;
      final single = best.circuits
          .where((c) => !c.locked && c.voltage == 120 && c.slot != null)
          .toList();
      void consider(List<PanelCircuit> candidate) {
        final next = PanelSchedule(circuits: candidate, spaces: spaces);
        if (next.differenceVa + 1e-8 < difference) {
          improvement = next;
          difference = next.differenceVa;
        }
      }

      for (final a in single) {
        for (var p = 1; p <= spaces; p++) {
          if (panelLine(p) != panelLine(a.slot!) && best.at(p) == null) {
            consider([
              for (final c in best.circuits) c.id == a.id ? c.placed(p) : c
            ]);
          }
        }
        for (final b in single.where((b) =>
            b.id.compareTo(a.id) > 0 &&
            panelLine(b.slot!) != panelLine(a.slot!))) {
          consider([
            for (final c in best.circuits)
              c.id == a.id
                  ? c.placed(b.slot)
                  : c.id == b.id
                      ? c.placed(a.slot)
                      : c
          ]);
        }
      }
      if (improvement == null) break;
      best = improvement!;
    }
    final byId = {for (final c in best.circuits) c.id: c};
    if (circuits.any((c) => c.slot != null && byId[c.id]!.slot == null) ||
        best.placedCount < placedCount ||
        (best.placedCount == placedCount &&
            best.differenceVa > differenceVa + 1e-8)) {
      return this;
    }
    return PanelSchedule(
        spaces: spaces, circuits: [for (final c in circuits) byId[c.id]!]);
  }
}

List<PanelCircuit> panelPracticeCircuits() => [
      PanelCircuit(
          id: 'example-kitchen',
          name: 'Small-appliance circuit 1',
          va: 1500,
          watts: 1500,
          voltage: 120,
          breaker: 20,
          slot: 1,
          assumed: true),
      PanelCircuit(
          id: 'example-kitchen-2',
          name: 'Small-appliance circuit 2',
          va: 1500,
          watts: 1500,
          voltage: 120,
          breaker: 20,
          slot: 6,
          assumed: true),
      PanelCircuit(
          id: 'example-laundry',
          name: 'Laundry',
          va: 1200,
          watts: 1200,
          voltage: 120,
          breaker: 20,
          slot: 2,
          assumed: true),
      PanelCircuit(
          id: 'example-lighting',
          name: 'Bedroom lighting',
          va: 600,
          watts: 600,
          voltage: 120,
          breaker: 15,
          slot: 5,
          assumed: true),
      PanelCircuit(
          id: 'example-heater',
          name: 'Water heater',
          va: 4500,
          watts: 4500,
          voltage: 240,
          breaker: 30,
          slot: 7,
          assumed: true),
    ];

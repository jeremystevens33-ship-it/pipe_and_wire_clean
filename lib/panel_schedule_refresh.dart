import 'dart:convert';
import 'panel_schedule_math.dart';

/// Three-way source refresh: imported rows follow the worksheet; user-edited
/// rows survive. Positions and explicit breaker choices are not source metadata.
PanelSchedule refreshPanelSource(PanelSchedule saved,
    List<PanelCircuit> baseline, List<PanelCircuit> incoming,
    {bool legacy = false}) {
  String metadata(PanelCircuit c) {
    final j = c.toJson()
      ..remove('slot')
      ..remove('locked')
      ..remove('breaker')
      ..remove('breakerSuggested')
      ..remove('note');
    return jsonEncode(j);
  }

  final old = {for (final c in baseline) c.id: c};
  final next = {for (final c in incoming) c.id: c};
  final rows = <PanelCircuit>[];
  final handled = <String>{};
  final removed = baseline
      .where((c) => !saved.circuits.any((s) => s.id == c.id))
      .map((c) => c.id)
      .toSet();
  for (final c in saved.circuits) {
    final original = old[c.id];
    final replacement = next[c.id];
    final legacyUnits = baseline
        .where((b) => c.id == 'dwelling-general'
            ? b.id.startsWith('dwelling-general-')
            : b.id.startsWith('${c.id}-unit-'))
        .toList();
    if (legacy &&
        c.assumed &&
        c.voltage == null &&
        original == null &&
        legacyUnits.isNotEmpty &&
        (legacyUnits.fold(0.0, (sum, b) => sum + b.va) - c.va).abs() < .01) {
      // Earlier imports had one unassigned general/quantity group. Its source
      // now supplies individual planning circuits instead of another question.
      continue;
    }
    bool legacyMissingVoltage() {
      if (!legacy ||
          original == null ||
          !c.assumed ||
          c.voltage != null ||
          c.slot != null) {
        return false;
      }
      final a = c.toJson()
        ..remove('slot')
        ..remove('locked')
        ..remove('breaker')
        ..remove('breakerSuggested')
        ..remove('note')
        ..remove('voltage')
        ..remove('equipmentVolts');
      final b = original.toJson()
        ..remove('slot')
        ..remove('locked')
        ..remove('breaker')
        ..remove('breakerSuggested')
        ..remove('note')
        ..remove('voltage')
        ..remove('equipmentVolts');
      return jsonEncode(a) == jsonEncode(b);
    }

    if (original != null &&
        (metadata(c) == metadata(original) || legacyMissingVoltage())) {
      handled.add(c.id);
      if (replacement != null) {
        final j = replacement.toJson();
        if (c.breaker != null && !c.breakerSuggested) {
          j['breaker'] = c.breaker;
          j['breakerSuggested'] = false;
        }
        if (c.voltage == replacement.voltage && replacement.voltage != null) {
          j['slot'] = c.slot;
          j['locked'] = c.locked;
        }
        rows.add(PanelCircuit.fromJson(j));
      }
    } else {
      if (replacement != null &&
          c.voltage == null &&
          replacement.voltage != null &&
          c.name == replacement.name &&
          (c.va - replacement.va).abs() < .01) {
        // Older draft metadata can lag its source snapshot. Fill missing facts
        // from that same equipment without replacing user-entered circuit data.
        rows.add(PanelCircuit.fromJson(c.toJson()
          ..['voltage'] = replacement.voltage
          ..['equipmentVolts'] = replacement.equipmentVolts));
      } else {
        rows.add(c);
      }
      handled.add(c.id);
    }
  }
  for (final c in incoming) {
    if (!handled.contains(c.id) && (legacy || !removed.contains(c.id))) {
      rows.add(c);
    }
  }
  final needed = rows.fold(0, (n, c) => n + c.poles);
  var spaces = saved.spaces;
  for (final size in panelSpaceOptions) {
    if (size >= needed && size >= spaces) {
      spaces = size;
      break;
    }
  }
  final result = PanelSchedule(circuits: rows, spaces: spaces);
  final changed = rows.length != saved.circuits.length ||
      List.generate(rows.length, (i) => i).any((i) =>
          jsonEncode(rows[i].toJson()) !=
          jsonEncode(saved.circuits[i].toJson()));
  final needsPlacement = rows.any((c) => c.voltage != null && c.slot == null);
  return changed || needsPlacement ? result.autoBalance() : result;
}

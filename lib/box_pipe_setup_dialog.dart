import 'box_app_dialog.dart';
import 'package:flutter/material.dart';
import 'box_connection_plan.dart';
import 'circuit_phase_colors.dart';
import 'box_panel_name_field.dart';
import 'box_neutral_circuit_dialog.dart';

typedef BoxSetupEnd = ({String id, String code, String role});

/// One sheet for a conduit; pairing a neutral is an explicit user choice.
Future<(BoxConnectionDraft, bool)?> showBoxPipeSetup(
    BuildContext context,
    String title,
    List<BoxSetupEnd> ends,
    BoxConnectionDraft original,
    bool byColor,
    {bool chooseMethod = true}) async {
  final draft = original.copy();
  final palette = draft.system == CircuitColorSystem.lowVoltage
      ? lowVoltagePhaseColors
      : highVoltagePhaseColors;
  var panel = ends.isEmpty ? '' : draft.panels[ends.first.id] ?? '';
  var panelEdited = false;
  var cancelled = false;
  final pairs = <String, String>{};
  final neutrals = ends.where((e) => e.role == 'N').toList();
  final hots = ends.where((e) => e.role == 'H').toList();
  for (final hot in hots) {
    final circuits = draft.circuits[hot.id] ?? {};
    final matches = neutrals
        .where((n) =>
            circuits.isNotEmpty &&
            (draft.circuits[n.id] ?? {}).containsAll(circuits) &&
            (draft.panels[n.id] ?? '').toLowerCase() ==
                (draft.panels[hot.id] ?? '').toLowerCase())
        .toList();
    if (matches.length == 1) pairs[hot.id] = matches.single.id;
  }
  final initialPairs = Map.of(pairs);
  BoxConnectionDraft prepared() {
    final output = draft.copy();
    final changed = <String>{};
    bool circuitChanged(String id) =>
        !(output.circuits[id] ?? {}).containsAll(original.circuits[id] ?? {}) ||
        !(original.circuits[id] ?? {}).containsAll(output.circuits[id] ?? {});
    for (final end in ends) {
      if (panelEdited) output.panels[end.id] = panel.trim();
      if (output.colors[end.id] != original.colors[end.id] ||
          circuitChanged(end.id) ||
          (output.panels[end.id] ?? '') != (original.panels[end.id] ?? '')) {
        changed.add(end.id);
      }
    }
    for (final neutral in neutrals) {
      final newCircuits = Set<int>.of(original.circuits[neutral.id] ?? {});
      var modified = false;
      for (final hot in hots) {
        final moved =
            pairs[hot.id] != initialPairs[hot.id] || circuitChanged(hot.id);
        if (!moved) continue;
        if (initialPairs[hot.id] == neutral.id) {
          newCircuits.removeAll(original.circuits[hot.id] ?? {});
          modified = true;
        }
        if (pairs[hot.id] == neutral.id) {
          newCircuits.addAll(output.circuits[hot.id] ?? {});
          modified = true;
          if (!panelEdited) {
            output.panels[neutral.id] = output.panels[hot.id] ?? '';
          }
        }
      }
      if (modified) {
        for (final hot in hots.where((h) => pairs[h.id] == neutral.id)) {
          newCircuits.addAll(output.circuits[hot.id] ?? {});
        }
        output.circuits[neutral.id] = newCircuits;
        changed.add(neutral.id);
      }
    }
    output.propagateMetadata(changed);
    return output;
  }

  final result = await showDialog<(BoxConnectionDraft, bool)>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, update) {
            final preview = byColor ? null : prepared();
            return BoxAppDialog(
              insetPadding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 24),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              backgroundColor: const Color(0xFF1D2124),
              title: Text('$title · setup',
                  style: const TextStyle(color: Colors.white)),
              content: SizedBox(
                  width: 480,
                  child: SingleChildScrollView(
                      child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (hots.isEmpty)
                        const Text(
                            'Add hot wires on the main dashboard to set up this pipe.',
                            style: TextStyle(color: Colors.white70)),
                      if (chooseMethod)
                        SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment(
                                  value: true, label: Text('By color')),
                              ButtonSegment(
                                  value: false, label: Text('By circuit'))
                            ],
                            selected: {
                              byColor
                            },
                            onSelectionChanged: (v) =>
                                update(() => byColor = v.single)),
                      BoxPanelNameField(
                          initialValue: panel,
                          fillColor: const Color(0xFF111416),
                          onChanged: (value) {
                            panel = value;
                            panelEdited = true;
                          }),
                      for (final end in hots) ...[
                        const SizedBox(height: 12),
                        Row(children: [
                          Text(end.code,
                              style: const TextStyle(color: Colors.white)),
                          const SizedBox(width: 12),
                          Expanded(
                              child: byColor
                                  ? Row(
                                      key: ValueKey('box-pipe-color-${end.id}'),
                                      children: [
                                          for (final color in palette)
                                            Expanded(
                                                child: Padding(
                                                    padding: const EdgeInsets.symmetric(
                                                        horizontal: 3),
                                                    child: Semantics(
                                                        button: true,
                                                        selected: draft.colors[end.id] ==
                                                            color.toARGB32(),
                                                        label:
                                                            boxHotColors[color.toARGB32()] ??
                                                                'Wire color',
                                                        child: Tooltip(
                                                            message:
                                                                boxHotColors[color.toARGB32()] ??
                                                                    'Wire color',
                                                            child: InkWell(
                                                                key: ValueKey(
                                                                    'box-pipe-swatch-${end.id}-${color.toARGB32()}'),
                                                                onTap: () =>
                                                                    update(() => draft.colors[end.id] = color.toARGB32()),
                                                                borderRadius: BorderRadius.circular(5),
                                                                child: Container(height: 44, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5), border: Border.all(color: draft.colors[end.id] == color.toARGB32() ? Colors.white : Colors.white38, width: draft.colors[end.id] == color.toARGB32() ? 3 : 1)), child: draft.colors[end.id] == color.toARGB32() ? Icon(Icons.check, size: 22, color: color.computeLuminance() > .5 ? Colors.black : Colors.white) : null))))))
                                        ])
                                  : DropdownButton<int>(
                                      key: ValueKey(
                                          'box-pipe-circuit-${end.id}'),
                                      isExpanded: true,
                                      dropdownColor: const Color(0xFF303030),
                                      value: (draft.circuits[end.id]?.length ??
                                                  0) ==
                                              1
                                          ? draft.circuits[end.id]!.single
                                          : 0,
                                      items: [
                                        for (var n = 0; n <= 42; n++)
                                          DropdownMenuItem(
                                              value: n,
                                              child: Text(
                                                  n == 0
                                                      ? 'No circuit'
                                                      : 'Circuit $n',
                                                  style: const TextStyle(
                                                      color: Colors.white)))
                                      ],
                                      onChanged: (v) => update(() {
                                            draft.circuits[end.id] =
                                                v == null || v == 0 ? {} : {v};
                                            draft.colors.remove(end.id);
                                          }))),
                        ]),
                        if (!byColor && neutrals.isNotEmpty)
                          DropdownButton<String>(
                              key: ValueKey('box-pipe-neutral-${end.id}'),
                              isExpanded: true,
                              dropdownColor: const Color(0xFF303030),
                              value: pairs[end.id] ?? '',
                              items: [
                                const DropdownMenuItem(
                                    value: '',
                                    child: Text('Pair neutral (optional)',
                                        style:
                                            TextStyle(color: Colors.white70))),
                                for (final n in neutrals)
                                  DropdownMenuItem(
                                      value: n.id,
                                      child: Text(n.code,
                                          style: const TextStyle(
                                              color: Colors.white)))
                              ],
                              onChanged: (v) =>
                                  update(() => pairs[end.id] = v ?? '')),
                      ],
                      if (!byColor && neutrals.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        const Align(
                            alignment: Alignment.centerLeft,
                            child: Text('Neutral sharing',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold))),
                        const Text(
                            'Circuit pairing records labels only. Shared neutrals can still count for derating; review each neutral with CC on the main dashboard.',
                            style:
                                TextStyle(color: Colors.white70, fontSize: 13)),
                        for (final n in neutrals)
                          Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                  '${n.code}: ${(preview!.circuits[n.id] ?? {}).isEmpty ? 'Unassigned' : boxCircuitList(preview.circuits[n.id]!)}',
                                  key: ValueKey(
                                      'box-pipe-neutral-summary-${n.id}'),
                                  style:
                                      const TextStyle(color: Colors.white70))),
                      ],
                    ],
                  ))),
              actions: [
                TextButton(
                    style: TextButton.styleFrom(
                        backgroundColor: Colors.transparent),
                    onPressed: () {
                      cancelled = true;
                      Navigator.pop(context);
                    },
                    child: const Text('Cancel')),
                TextButton(
                    key: const ValueKey('box-pipe-setup-save'),
                    style: TextButton.styleFrom(
                        backgroundColor: const Color(0xFFB71C1C),
                        side: const BorderSide(color: Color(0xFFF1746C))),
                    onPressed: () {
                      Navigator.pop(context, (prepared(), byColor));
                    },
                    child: const Text('Apply'))
              ],
            );
          }));
  return result ?? (cancelled ? null : (prepared(), byColor));
}

const boxHotColors = <int, String>{
  0xFF000000: 'Black',
  0xFFF44336: 'Red',
  0xFF2196F3: 'Blue',
  0xFF795548: 'Brown',
  0xFFFF9800: 'Orange',
  0xFFFFEB3B: 'Yellow',
};

import 'box_app_dialog.dart';
import 'package:flutter/material.dart';
import 'box_panel_name_field.dart';

String boxCircuitList(Set<int> circuits) =>
    (circuits.toList()..sort()).join(' / ');

/// Circuit labels for existing neutral conductors; this does not set CCC status
/// or add conductors. Multiple circuits are selected in one operation.
Future<(Set<int>, String)?> showBoxNeutralCircuits(BuildContext context,
    {required Set<int> circuits, required String panel}) async {
  final selected = Set<int>.of(circuits);
  var panelName = panel;
  var cancelled = false;
  final result = await showDialog<(Set<int>, String)>(
    context: context,
    builder: (dialog) => StatefulBuilder(
        builder: (dialog, update) => BoxAppDialog(
              backgroundColor: const Color(0xFF242424),
              title: const Text('Neutral circuits',
                  style: TextStyle(color: Colors.white)),
              content: SizedBox(
                  width: 360,
                  child: ConstrainedBox(
                      constraints: BoxConstraints(
                          maxHeight: MediaQuery.sizeOf(dialog).height * .6),
                      child: SingleChildScrollView(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                            BoxPanelNameField(
                                initialValue: panelName,
                                onChanged: (value) => panelName = value.trim()),
                            const SizedBox(height: 12),
                            Text(
                                selected.isEmpty
                                    ? 'Choose circuit numbers'
                                    : '${selected.length == 1 ? 'Circuit' : 'Shared with'}: ${boxCircuitList(selected)}',
                                key: const ValueKey(
                                    'box-neutral-circuits-summary'),
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            const Text('Tap every circuit this neutral serves.',
                                style: TextStyle(color: Colors.white70)),
                            const SizedBox(height: 6),
                            const Text(
                                'Labels do not verify an allowed shared-neutral circuit or its derating count. Verify the actual phases and set neutral CCC separately with CC on the main dashboard.',
                                style: TextStyle(color: Colors.white70, fontSize: 13)),
                            const SizedBox(height: 10),
                            Wrap(spacing: 6, runSpacing: 6, children: [
                              for (var n = 1; n <= 42; n++)
                                FilterChip(
                                    key: ValueKey('box-neutral-circuit-$n'),
                                    label: Text('$n'),
                                    selected: selected.contains(n),
                                    showCheckmark: false,
                                    labelStyle: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: selected.contains(n)
                                            ? FontWeight.bold
                                            : FontWeight.normal),
                                    backgroundColor: const Color(0xFF343638),
                                    selectedColor: const Color(0xFFE53935),
                                    side:
                                        const BorderSide(color: Colors.white54),
                                    onSelected: (value) => update(() {
                                          if (value) {
                                            selected.add(n);
                                          } else {
                                            selected.remove(n);
                                          }
                                        })),
                            ]),
                          ])))),
              actions: [
                TextButton(
                    key: const ValueKey('box-neutral-circuits-clear'),
                    onPressed: () => update(selected.clear),
                    child: const Text('Clear')),
                TextButton(
                    onPressed: () {
                      cancelled = true;
                      Navigator.pop(dialog);
                    },
                    child: const Text('Cancel')),
                TextButton(
                    key: const ValueKey('box-neutral-circuits-assign'),
                    onPressed: () => Navigator.pop(
                        dialog, (Set<int>.of(selected), panelName.trim())),
                    child: const Text('Assign')),
              ],
            )),
  );
  return result ??
      (cancelled ? null : (Set<int>.of(selected), panelName.trim()));
}

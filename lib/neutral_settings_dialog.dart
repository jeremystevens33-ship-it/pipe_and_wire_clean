import 'package:flutter/material.dart';

const neutralNotCountedLabel = 'Not counted for derating';
const neutralCountedLabel = 'Counts for derating';
const neutralNotCountedHelp =
    'Opposite legs of a 120/240V MWBC, or all three wye phases, when the neutral carries only imbalance current.';
const neutralCountedHelp =
    'One hot + neutral; two phases + neutral on wye; or all three wye phases with mostly nonlinear loads.';
const neutralCountingReminder =
    'Shared does not automatically mean not counted. Every neutral still counts for conduit fill. Use NEC: Learn More to match the actual circuit.';

class NeutralSettingsSelection {
  const NeutralSettingsSelection(this.nextCounts, this.existingCounts);
  final bool nextCounts;
  final List<bool> existingCounts;
}

/// Edits a draft: changing the next-wire default never rewrites existing wires.
class NeutralSettingsDialog extends StatefulWidget {
  const NeutralSettingsDialog(
      {super.key,
      required this.nextCounts,
      required this.labels,
      required this.existingCounts,
      required this.onLearnMore});
  final bool nextCounts;
  final List<String> labels;
  final List<bool> existingCounts;
  final VoidCallback onLearnMore;
  @override
  State<NeutralSettingsDialog> createState() => _NeutralSettingsDialogState();
}

class _NeutralSettingsDialogState extends State<NeutralSettingsDialog> {
  bool? _nextCounts;
  late final List<bool> _counts = List.of(widget.existingCounts);
  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: const Color(0xFF2C3030),
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(14),
        title: const Text('Neutral settings',
            style: TextStyle(color: Colors.white)),
        content: SizedBox(
            width: 420,
            height: MediaQuery.sizeOf(context).height * .55,
            child: SingleChildScrollView(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  const Text('Next neutral added',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold)),
                  const Text(
                      'New work counts neutrals by default. Exclude one only after verifying the applicable NEC case.',
                      style: TextStyle(color: Colors.white70, fontSize: 14)),
                  for (final option in [
                    (false, neutralNotCountedLabel, neutralNotCountedHelp),
                    (true, neutralCountedLabel, neutralCountedHelp)
                  ])
                    ListTile(
                        contentPadding: EdgeInsets.zero,
                        key: ValueKey(option.$1
                            ? 'neutral-next-dedicated'
                            : 'neutral-next-shared'),
                        leading: Icon(
                            _nextCounts == option.$1
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: Colors.white),
                        title: Text(option.$2,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 16)),
                        subtitle: Text(option.$3,
                            style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        onTap: () => setState(() => _nextCounts = option.$1)),
                  const Text('This choice does not change existing neutrals.',
                      style: TextStyle(color: Colors.white70, fontSize: 14)),
                  const SizedBox(height: 8),
                  const Text(neutralCountingReminder,
                      style: TextStyle(color: Colors.white70, fontSize: 14)),
                  const Divider(color: Colors.white38, height: 24),
                  const Text('Existing neutrals · active pipe',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold)),
                  if (_counts.isEmpty)
                    const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text('No neutrals added yet.',
                            style: TextStyle(color: Colors.white70))),
                  for (var index = 0; index < _counts.length; index++)
                    SwitchListTile(
                        key: ValueKey('neutral-existing-$index'),
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                            'Neutral ${index + 1} · ${widget.labels[index]}',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 16)),
                        subtitle: Text(
                            _counts[index]
                                ? 'Counts for derating'
                                : 'Not counted for derating',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 14)),
                        activeThumbColor: Colors.white,
                        activeTrackColor: const Color(0xFFC62828),
                        inactiveThumbColor: Colors.white70,
                        inactiveTrackColor: const Color(0xFF555555),
                        value: _counts[index],
                        onChanged: (value) =>
                            setState(() => _counts[index] = value)),
                  const Text(
                      'Set each neutral according to its circuit. Use NEC guidance to review its classification.',
                      style: TextStyle(color: Colors.white70, fontSize: 14)),
                ]))),
        actions: [
          TextButton(
              onPressed: () {
                Navigator.pop(context);
                widget.onLearnMore();
              },
              child: const Text('NEC: Learn More',
                  style: TextStyle(color: Colors.white))),
          TextButton(
              onPressed: () => Navigator.pop(context),
              child:
                  const Text('Cancel', style: TextStyle(color: Colors.white))),
          ElevatedButton(
              key: const ValueKey('neutral-settings-save'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFC62828),
                  foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(
                  context,
                  NeutralSettingsSelection(
                      _nextCounts ?? widget.nextCounts, List.of(_counts))),
              child: const Text('Save')),
        ],
      );
}

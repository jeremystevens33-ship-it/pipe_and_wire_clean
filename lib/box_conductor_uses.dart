import 'package:flutter/material.dart';

enum BoxConductorUse { spliceOrTermination, pullThrough, longLoop }

class BoxConductorEntry {
  const BoxConductorEntry({required this.id, required this.pipeId,
    required this.label, required this.matchKey, required this.volume,
    this.use = BoxConductorUse.spliceOrTermination, this.partnerId});
  final String id, pipeId, label, matchKey;
  final double volume;
  final BoxConductorUse use;
  final String? partnerId;
}

class BoxConductorChoice {
  const BoxConductorChoice(this.use, this.partnerId);
  final BoxConductorUse use;
  final String? partnerId;
}

/// NEC 2023 314.16(B)(1). A validated pair is the same unbroken conductor
/// represented at two raceway entries, not two separate spliced conductors.
double boxConductorVolume(Iterable<BoxConductorEntry> entries) {
  final byId = {for (final entry in entries) entry.id: entry};
  final counted = <String>{};
  var volume = 0.0;
  for (final entry in byId.values) {
    if (!counted.add(entry.id)) continue;
    final partner = byId[entry.partnerId];
    if (entry.use != BoxConductorUse.spliceOrTermination && partner != null &&
        partner.partnerId == entry.id && partner.use == entry.use &&
        partner.matchKey == entry.matchKey && partner.pipeId != entry.pipeId) {
      counted.add(partner.id);
    }
    volume += entry.volume * (entry.use == BoxConductorUse.longLoop ? 2 : 1);
  }
  return volume;
}

int linkedPullThroughCount(Iterable<BoxConductorEntry> entries) {
  final byId = {for (final entry in entries) entry.id: entry};
  return byId.values.where((entry) {
    final partner = byId[entry.partnerId];
    return entry.use == BoxConductorUse.pullThrough && partner != null &&
        partner.use == entry.use && partner.partnerId == entry.id &&
        partner.matchKey == entry.matchKey && partner.pipeId != entry.pipeId;
  }).length ~/ 2;
}

class BoxConductorUsesDialog extends StatefulWidget {
  const BoxConductorUsesDialog({super.key, required this.entries, this.pullThroughOnly = false,
    this.focusPipeId});
  final List<BoxConductorEntry> entries;
  final bool pullThroughOnly;
  final String? focusPipeId;
  @override
  State<BoxConductorUsesDialog> createState() => _BoxConductorUsesDialogState();
}

class _BoxConductorUsesDialogState extends State<BoxConductorUsesDialog> {
  late final Map<String, BoxConductorChoice> choices = {
    for (final entry in widget.entries)
      entry.id: BoxConductorChoice(entry.use,
        widget.entries.any((other) => other.id == entry.partnerId &&
          other.partnerId == entry.id && other.pipeId != entry.pipeId &&
          other.matchKey == entry.matchKey && other.use == entry.use &&
          entry.use != BoxConductorUse.spliceOrTermination) ? entry.partnerId : null),
  };

  void unlink(String id) {
    final old = choices[id]!;
    final partner = choices[old.partnerId];
    if (partner?.partnerId == id) {
      choices[old.partnerId!] = BoxConductorChoice(partner!.use, null);
    }
    choices[id] = BoxConductorChoice(old.use, null);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: const Color(0xFF242424),
    title: Text(widget.pullThroughOnly ? 'Pull-through wires' : 'Wire details',
      style: const TextStyle(color: Colors.white)),
    content: SizedBox(width: 520, height: MediaQuery.sizeOf(context).height * .58,
      child: ListView(children: [
        if (widget.pullThroughOnly)
          const Text('Select the matching entry in another pipe only when it is '
            'the same unbroken wire. It counts once. Separate wires joined by a '
            'splice stay separate. Long-loop options are under Show tips → Wire details.',
            style: TextStyle(color: Colors.white70))
        else ...[
        const Text('NEC 2023 · 314.16(B)(1)\n'
          'Spliced/terminated ends: one allowance each. Unbroken pull-through: '
          'one allowance for the conductor. A loop or coil at least 12 inches long: '
          'two allowances. Each allowance uses that conductor’s own size.',
          style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 12),
        const Text('Pigtails wholly inside the box do not add conductor fill. '
          'Do not add them to the pipe wire inventory. Device, clamp and grounding '
          'allowances still apply. Grounds are counted separately.',
          style: TextStyle(color: Colors.white70)),
        ],
        const SizedBox(height: 12),
        for (final entry in widget.entries.where((entry) =>
            (widget.focusPipeId == null || entry.pipeId == widget.focusPipeId) &&
            (!widget.pullThroughOnly || choices[entry.id]!.use != BoxConductorUse.longLoop))) ...[
          const Divider(color: Colors.white24),
          Text(entry.label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          if (!widget.pullThroughOnly) DropdownButton<BoxConductorUse>(
            key: ValueKey('box-conductor-use-${entry.id}'),
            isExpanded: true, value: choices[entry.id]!.use,
            dropdownColor: const Color(0xFF303030),
            style: const TextStyle(color: Colors.white, fontSize: 15),
            items: const [
              DropdownMenuItem(value: BoxConductorUse.spliceOrTermination,
                child: Text('Spliced / terminated end · 1', maxLines: 2)),
              DropdownMenuItem(value: BoxConductorUse.pullThrough,
                child: Text('Unbroken pull-through · 1', maxLines: 2)),
              DropdownMenuItem(value: BoxConductorUse.longLoop,
                child: Text('Unbroken loop ≥12 inches · 2', maxLines: 2)),
            ],
            onChanged: (use) {
              if (use == null) return;
              setState(() { unlink(entry.id); choices[entry.id] = BoxConductorChoice(use, null); });
            },
          ),
          if (widget.pullThroughOnly || choices[entry.id]!.use != BoxConductorUse.spliceOrTermination) ...[
            if (!widget.pullThroughOnly) const Text('If its other end is listed in another pipe, link it here '
              'so the same unbroken conductor is not counted twice.',
              style: TextStyle(color: Colors.white70, fontSize: 13)),
            DropdownButton<String>(
              key: ValueKey('box-conductor-partner-${entry.id}'),
              isExpanded: true, value: choices[entry.id]!.partnerId ?? '',
              dropdownColor: const Color(0xFF303030),
              style: const TextStyle(color: Colors.white, fontSize: 14),
              items: [
                DropdownMenuItem(value: '', child: Text(widget.pullThroughOnly
                  ? 'Separate wire / no link' : 'No other entry linked')),
                for (final other in widget.entries)
                  if (other.pipeId != entry.pipeId && other.matchKey == entry.matchKey &&
                      (!widget.pullThroughOnly || choices[other.id]!.use != BoxConductorUse.longLoop))
                    DropdownMenuItem(value: other.id,
                      child: Text(other.label, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (id) => setState(() {
                final use = widget.pullThroughOnly ? BoxConductorUse.pullThrough : choices[entry.id]!.use;
                unlink(entry.id);
                if (widget.pullThroughOnly) {
                  choices[entry.id] = const BoxConductorChoice(BoxConductorUse.spliceOrTermination, null);
                }
                if (id == null || id.isEmpty) return;
                unlink(id);
                choices[entry.id] = BoxConductorChoice(use, id);
                choices[id] = BoxConductorChoice(use, entry.id);
              }),
            ),
          ],
        ],
        if (widget.entries.isEmpty)
          const Text('Add conductors on the main dashboard first.', style: TextStyle(color: Colors.white)),
      ])),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context),
        child: const Text('Cancel', style: TextStyle(color: Colors.white))),
      TextButton(key: const ValueKey('box-conductor-uses-save'),
        onPressed: () => Navigator.pop(context, choices),
        child: const Text('Save', style: TextStyle(color: Colors.white))),
    ],
  );
}

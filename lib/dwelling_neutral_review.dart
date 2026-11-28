import 'package:flutter/material.dart';
import 'dwelling_neutral_math.dart';
import 'dwelling_result_cards.dart';

class DwellingNeutralReview extends StatelessWidget {
  const DwellingNeutralReview(
      {super.key,
      required this.result,
      required this.onChanged,
      this.automatic = false,
      this.onEditEquipment});
  final DwellingNeutral2023 result;
  final bool automatic;
  final ValueChanged<String>? onEditEquipment;
  final void Function(String, NeutralConnection) onChanged;
  @override
  Widget build(BuildContext context) => Column(children: [
        if (automatic) ...[
          const Text('Neutral load • calculated from your equipment',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text(
              'Loads confirmed as 240 V only contribute no neutral load. The app uses the planned circuit allocation for 120 V loads and the permitted cooking/dryer demand. A balanced panel does not make the service neutral load zero.',
              style: TextStyle(fontSize: 17, height: 1.4)),
          for (final load in result.loads
              .where((l) => result.connection(l) == NeutralConnection.unknown))
            ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(load.label),
                subtitle: const Text(
                    'Connection missing • full-size neutral retained'),
                trailing: onEditEquipment == null
                    ? null
                    : IconButton(
                        tooltip: 'Complete equipment details',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => onEditEquipment!(load.key))),
          ExpansionTile(title: const Text('Neutral load breakdown'), children: [
            for (final load in result.loads)
              ListTile(
                  title: Text(load.label),
                  subtitle: Text(result.connection(load).label),
                  trailing: Text(
                      '${result.neutralContribution(load).toStringAsFixed(0)} VA')),
            const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                    'Category contributions before line allocation and motor allowance. The larger calculated line-to-neutral demand sizes the neutral.')),
          ]),
        ],
        ExpansionTile(
            initiallyExpanded: !automatic && result.pending > 0,
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.fromLTRB(0, 16, 0, 12),
            title: Text(automatic
                ? 'Advanced connection overrides'
                : 'Neutral connections'),
            subtitle: Text(result.pending == 0
                ? 'Connections selected • tap to review'
                : '${result.pending} connection ${result.pending == 1 ? "choice" : "choices"} needed'),
            children: [
              const Text(
                  'Choose how each load is connected. Straight 240 V loads do not use the service neutral. Use the cooking/dryer choice for ordinary 120/240 V household equipment. General circuits may be distributed between lines; choose a single line if that is how the calculated load is assigned.'),
              const SizedBox(height: 16),
              for (final load in result.loads) ...[
                Text(load.label,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                DropdownButtonFormField<NeutralConnection>(
                    key: ValueKey('neutral-${load.key}'),
                    initialValue: result.connection(load),
                    isExpanded: true,
                    decoration: const InputDecoration(
                        labelText: 'Connection', border: OutlineInputBorder()),
                    items: [
                      for (final c in load.connections)
                        DropdownMenuItem(value: c, child: Text(c.label))
                    ],
                    onChanged: (c) {
                      if (c != null) onChanged(load.key, c);
                    }),
                const SizedBox(height: 16),
              ],
              const Text(
                  'Use verified wiring, not guessed line assignments. A 240 V nameplate alone does not establish whether an appliance uses a neutral. Tap NEC for the calculation rules.'),
            ]),
        const SizedBox(height: 12),
        DwellingResultCard(
            title: result.pending > 0
                ? 'NEUTRAL DEMAND PREVIEW'
                : 'CALCULATED NEUTRAL DEMAND',
            value: result.pending > 0 && automatic
                ? 'Pending details'
                : '${result.amps.toStringAsFixed(2)} A',
            large: true,
            color: result.pending > 0 ? Colors.orange : Colors.white,
            subtitle: result.pending > 0
                ? 'Finish the connection review before using a reduced neutral.'
                : 'Larger calculated line-to-neutral demand'),
        const SizedBox(height: 12),
      ]);
}

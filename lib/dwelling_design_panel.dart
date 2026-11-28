import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'dwelling_design_math.dart';
import 'dwelling_result_cards.dart';
import 'dwelling_neutral_math.dart';

class DwellingDesignPanel extends StatelessWidget {
  const DwellingDesignPanel(
      {super.key,
      required this.demandVa,
      required this.options,
      required this.loadReviewed,
      required this.confirmed,
      required this.assumed,
      required this.neutral,
      this.neutralReview,
      required this.onChanged,
      required this.onConfirm});
  final double demandVa;
  final DwellingDesignOptions options;
  final bool loadReviewed, confirmed, assumed;
  final DwellingNeutral2023 neutral;
  final Widget? neutralReview;
  final ValueChanged<DwellingDesignOptions> onChanged;
  final ValueChanged<bool> onConfirm;
  @override
  Widget build(BuildContext context) {
    final o = options.copyWith(
        path: DwellingWirePath.service,
        neutralCurrent: options.calculateNeutral && neutral.pending == 0
            ? neutral.amps.toString()
            : '',
        highestLeg: neutral.pending == 0
            ? math
                .max(demandVa / 240,
                    math.max(neutral.highestLineAmps, neutral.amps))
                .toString()
            : '');
    DwellingDesign2023? design;
    DwellingDesign2023? fullNeutral;
    String? error;
    try {
      design = DwellingDesign2023(demandVa: demandVa, options: o);
      fullNeutral = DwellingDesign2023(
          demandVa: demandVa, options: o.copyWith(neutralCurrent: ''));
    } on ArgumentError catch (e) {
      error = e.message.toString();
    }
    final material =
        o.material == DwellingWireMaterial.copper ? 'copper' : 'aluminum';
    final neutralReady = !options.calculateNeutral || neutral.pending == 0;
    final pending = !loadReviewed || !confirmed || !neutralReady;
    return Column(children: [
      if (assumed)
        const Text('PRACTICE / ASSUMED INPUTS',
            style:
                TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
      if (pending)
        const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(
                'PLANNING SIZES • Confirm the load review and installation conditions below.',
                style: TextStyle(
                    color: Colors.orange, fontWeight: FontWeight.bold))),
      const Text('Service entrance • 120/240 V single phase • one set',
          style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Sizing options'),
          subtitle: Text(
              '${o.material == DwellingWireMaterial.copper ? "Copper" : "Aluminum"} • ${o.dwellingAllowance ? "dwelling allowance" : "full ampacity"} • ${options.calculateNeutral ? "reduced neutral review" : "full-size neutral"}'),
          children: [
            DropdownButtonFormField<DwellingWireMaterial>(
                initialValue: o.material,
                decoration: const InputDecoration(
                    labelText: 'Hot / neutral material',
                    border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(
                      value: DwellingWireMaterial.copper,
                      child: Text('Copper')),
                  DropdownMenuItem(
                      value: DwellingWireMaterial.aluminum,
                      child: Text('Aluminum'))
                ],
                onChanged: (v) => onChanged(options.copyWith(material: v))),
            SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Dwelling wire allowance (NEC 310.12)'),
                subtitle: const Text(
                    'May allow smaller hot wires when this 100–400 A supply serves the entire home. Leave off for ordinary ampacity sizing.'),
                value: o.dwellingAllowance,
                onChanged: (v) =>
                    onChanged(options.copyWith(dwellingAllowance: v))),
            SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Size neutral from entered loads'),
                subtitle: const Text(
                    'Uses equipment connections and the planned circuit layout. Off keeps a full-size neutral.'),
                value: options.calculateNeutral,
                onChanged: (value) =>
                    onChanged(options.copyWith(calculateNeutral: value))),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
                isExpanded: true,
                initialValue: o.mainOverride,
                decoration: const InputDecoration(
                    labelText: 'Main breaker rating',
                    border: OutlineInputBorder()),
                items: [
                  const DropdownMenuItem(
                      value: 0, child: Text('Choose from calculated load')),
                  for (final rating in dwellingMainRatings)
                    DropdownMenuItem(value: rating, child: Text('$rating A'))
                ],
                onChanged: (v) => onChanged(options.copyWith(mainOverride: v))),
            const SizedBox(height: 12),
            DropdownButtonFormField<DwellingElectrode>(
                initialValue: o.electrode,
                isExpanded: true,
                decoration: const InputDecoration(
                    labelText: 'Electrode connection • copper GEC',
                    border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(
                      value: DwellingElectrode.table,
                      child: Text('Full table / combined electrode system')),
                  DropdownMenuItem(
                      value: DwellingElectrode.rodsOnly,
                      child: Text('Serving rods / pipe / plate only')),
                  DropdownMenuItem(
                      value: DwellingElectrode.concreteOnly,
                      child: Text('Serving concrete-encased electrode only'))
                ],
                onChanged: (v) => onChanged(options.copyWith(electrode: v))),
            const SizedBox(height: 12),
          ]),
      const SizedBox(height: 16),
      if (neutral.pending == 0)
        DwellingResultGrid(children: [
          DwellingResultCard(
              title: 'L1 • CALCULATED LOAD',
              value: '${neutral.line1Amps.toStringAsFixed(2)} A',
              subtitle: 'Based on planned circuit allocation'),
          DwellingResultCard(
              title: 'L2 • CALCULATED LOAD',
              value: '${neutral.line2Amps.toStringAsFixed(2)} A',
              subtitle: 'Check against the installed circuit layout'),
        ]),
      if (options.calculateNeutral && neutralReview != null) neutralReview!,
      if (error != null)
        Padding(
            padding: const EdgeInsets.all(12),
            child: Text(error, style: const TextStyle(color: Colors.orange))),
      if (design != null) ...[
        DwellingResultGrid(children: [
          DwellingResultCard(
              title:
                  pending ? 'PROPOSED MAIN BREAKER' : 'SELECTED MAIN BREAKER',
              value: '${design.mainAmps} A',
              large: true,
              color: const Color(0xFFE53935),
              subtitle:
                  'Design current ${design.requiredAmps.toStringAsFixed(2)} A'),
          DwellingResultCard(
              title: 'HOT CONDUCTORS • 2',
              value: design.hot.size,
              large: true,
              subtitle:
                  '$material • ${design.hot.ampacity(o.material)} A at 75°C\n${o.dwellingAllowance ? "310.12 dwelling allowance" : "310.16 full ampacity"}'),
          DwellingResultCard(
              title: 'NEUTRAL • 1',
              value: design.neutralWire.size,
              large: true,
              subtitle: options.calculateNeutral && neutral.pending == 0
                  ? '$material • ${neutral.amps.toStringAsFixed(2)} A calculated neutral\nFull-size alternative: ${fullNeutral!.neutralWire.size}\n${design.neutralWire.size == fullNeutral.neutralWire.size ? "Minimum size / ampacity still requires this size" : "Smaller wire meets calculated load and minimum size"}'
                  : '$material • full-size neutral\n${neutral.pending > 0 && options.calculateNeutral ? "Missing equipment connection details; no reduction applied" : "No neutral reduction applied"}'),
          DwellingResultCard(
              title: 'GROUNDING ELECTRODE CONDUCTOR',
              value: design.gecCopper.size,
              subtitle:
                  'Copper • 250.66\n${o.path == DwellingWirePath.feeder ? "Where an electrode connection is required, such as a separate building" : "At service grounding electrode connection"}'),
        ]),
        const Text(
            'Sizes assume 75°C terminals and the installation conditions below.'),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.fromLTRB(8, 16, 8, 12),
          title: const Text('Sizing conditions & wire explanations'),
          children: [
            Text(
                'Neutral minimum: ${design.neutralMinimum.size} $material. This is the smallest permitted by the service bonding minimum check, not necessarily the selected wire. The NEUTRAL result above must meet both this minimum and its calculated load. The grounding electrode conductor has a separate purpose and size check.'),
            const SizedBox(height: 12),
            if (options.calculateNeutral)
              Text(
                  'Neutral demand: line 1 ${(neutral.line1NeutralVa / 120).toStringAsFixed(2)} A; line 2 ${(neutral.line2NeutralVa / 120).toStringAsFixed(2)} A. The larger governs. Check the selected circuit distribution against the installation.'),
            const SizedBox(height: 12),
            Text(
                'Downstream feeder ground reference: ${design.feederEgcCopper.size} copper for this breaker rating. This is separate from the service grounding electrode conductor.'),
            const SizedBox(height: 12),
            const Text(
                'The whole-home allowance uses 83% of the qualifying service rating for hot-wire ampacity. Calculated load and main rating stay unchanged.'),
            const SizedBox(height: 12),
            const Text(
                'Baseline: one set, 75°C terminals, suitable insulation, 30°C ambient and no more than three current-carrying conductors. No correction, adjustment or voltage-drop upsizing. Cable limits, parallel sets, taps, fault/interrupting ratings and utility requirements need separate checks.'),
            const SizedBox(height: 8),
            const Text(
                'Bond neutral at the service disconnect; keep neutral and equipment ground separate downstream.'),
            const SizedBox(height: 8),
            const Text(
                'Electrode-only size allowances apply only to that dedicated connection. Protect smaller GECs as required. Tap NEC for grounding and bonding details.'),
          ],
        ),
        CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Installation conditions checked'),
            subtitle: const Text(
                'Installation conditions, actual line loading and equipment ratings verified.'),
            value: confirmed && neutralReady,
            onChanged: loadReviewed && neutralReady
                ? (v) => onConfirm(v ?? false)
                : null),
        if (!loadReviewed)
          const Text(
              'Complete the load and motor review on Results before confirming wire sizing.',
              style: TextStyle(color: Colors.orange)),
        if (!neutralReady)
          const Text(
              'Complete missing connection details with the equipment, or turn off calculated neutral sizing to keep a full-size neutral.',
              style: TextStyle(color: Colors.orange)),
      ],
    ]);
  }
}

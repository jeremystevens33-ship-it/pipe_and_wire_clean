import 'package:flutter/material.dart';
import 'service_neutral_sizing_code_screen.dart';

import 'code_topic_screen.dart';
import 'ampacity_derating_code_screen.dart';

class NeutralCccCodeScreen extends StatelessWidget {
  const NeutralCccCodeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final topic = CodeTopic(
      id: 'neutral_current_carrying_conductor',
      title: 'Shared neutral: when does it count for derating?',
      shortAnswer:
          'A shared neutral can count for derating. First identify the supply system, which phases share it, and the load type. Sharing a neutral and excluding it from the current-carrying count are separate decisions.',
      corePoints: const [
        'One hot plus its dedicated neutral counts as TWO current-carrying conductors (CCC). Three such circuits count as six CCC.',
        'A neutral excluded from the derating count is still a physical wire: include its area in conduit fill. Grounds count for conduit fill too, but never as CCC.',
        'Count every qualifying CCC in the raceway, not just the circuit you are adding. A different count can change the adjustment factor; it does not by itself determine the permitted breaker or wire size.',
      ],
      expandSections: const [
        CodeExpandSection(
          heading: 'When may circuits share one neutral?',
          bullets: [
            'For ordinary branch-circuit wiring, use a properly arranged multiwire branch circuit (MWBC), not a neutral borrowed from another circuit or panel. The hot conductors have voltage between them and the same nominal voltage to their common neutral.',
            'On 120/240V single-phase, use opposite legs. On 120/208V or 277/480V wye, use different phases: two phases may share one neutral, or all three phases may share one neutral. Their derating counts differ below.',
            'Two hots on the SAME leg or phase do not form this arrangement: their neutral currents add. Circuit numbers or wire colors alone do not prove the phase arrangement; verify the actual panel and supply.',
            'The ordinary MWBC serves line-to-neutral loads. Line-to-line or mixed loads require the specific allowances in 210.4(C); neutral sizing and equipment/protection compatibility still apply.',
          ],
        ),
        CodeExpandSection(
          heading: 'What else must the shared-neutral circuit include?',
          bullets: [
            'Use the same originating panel/equipment and route the circuit conductors together, subject to the specific NEC exceptions. Keep the associated hot conductors and neutral identified/grouped. (210.4(A), (D); 200.4(B); 300.3(B))',
            'Provide a means to disconnect all associated hot conductors simultaneously at the origin. For the permitted line-to-neutral arrangement, identified handle ties or an appropriate common-trip breaker are options; do not assume arbitrary adjacent breakers qualify. (210.4(B); 240.15(B))',
            'Device removal must not interrupt a continuing MWBC neutral. Splice that continuing neutral independently of the device and connect the device with a pigtail where needed. An open shared neutral can expose loads to damaging voltage. (300.13(B))',
            'Use GFCI/AFCI protection and connections suitable for the actual shared-neutral arrangement and follow the equipment instructions. Selecting shared circuit labels in Box View does not verify these installation conditions.',
          ],
        ),
        CodeExpandSection(
          heading:
              'Two opposite legs of 120/240V sharing a neutral: does it count?',
          bullets: [
            'No, when the neutral carries only the unbalanced current from the other conductors of that same circuit. (310.15(E)(1))',
            'Example: opposite legs supplying 12A and 8A of linear load leave 4A on the shared neutral. Count the two hots for adjustment, not that neutral.',
            'The loads do not have to be perfectly balanced. Carrying imbalance current alone does not make the neutral count.',
            'This is a single-phase 120/240V arrangement. Do not apply this answer to two phases of a three-phase wye system.',
          ],
        ),
        CodeExpandSection(
          heading:
              'Two phases of a three-phase wye system sharing a neutral: does it count?',
          bullets: [
            'Yes. In a three-wire circuit using two phases and the neutral of a four-wire, three-phase wye system, count all three. This applies even with linear loads. (310.15(E)(2))',
            'Examples include two phases plus neutral from a 120/208V or 277/480V wye system.',
            'Those phases are 120° apart, not the opposite legs of a 120/240V single-phase system. Their neutral currents do not cancel the same way.',
          ],
        ),
        CodeExpandSection(
          heading:
              'All three phases plus neutral on a wye circuit: does it count?',
          bullets: [
            'With linear loads, a neutral carrying only the imbalance of the three phases need not count for adjustment. Count the three phase conductors. (310.15(E)(1))',
            'When the major portion of the load is nonlinear, count the neutral too: four current-carrying conductors. (310.15(E)(3))',
            'Electronic loads such as LED drivers and computer power supplies can produce triplen harmonics that add in the neutral instead of canceling. Evaluate the load; the presence of a single LED fixture alone is not the rule.',
            'Counting the neutral can move the circuit into a lower ampacity factor. It does not change whether that wire counts for conduit fill—it always does.',
          ],
        ),
        CodeExpandSection(
          heading: 'Does a shared neutral eliminate all derating?',
          bullets: [
            'No. Example: six hots arranged as two complete A/B/C groups on a wye system, each with one neutral carrying only imbalance current, give six CCC and eight physical circuit wires. The ordinary 4–6 CCC adjustment factor is 80%.',
            'If those full three-phase groups instead supply mostly nonlinear loads, count both neutrals: eight CCC and the ordinary 7–9 CCC factor is 70%. The same eight physical wires still count for conduit fill.',
            'If each of the six hots has its own dedicated neutral, count twelve CCC and twelve physical circuit wires; the ordinary 10–20 CCC factor is 50%. Grounds are additional physical wires, not CCC.',
            'Fewer wires do not always change the factor: nine hots plus nine counted neutrals give eighteen CCC; nine hots plus three counted shared neutrals give twelve CCC. Both are in the 10–20 CCC / 50% bracket, although twelve physical circuit wires occupy less conduit space than eighteen.',
            'These examples assume the ordinary raceway adjustment rule applies. Temperature correction, terminal ratings, continuous loads, conductor sizing and applicable exceptions still need their separate checks.',
          ],
        ),
        CodeExpandSection(
          heading: 'How do I set this in Pipe + Box Fill?',
          bullets: [
            'Add only the actual hot, neutral and ground wires in each pipe. A shared neutral is one wire, not one neutral entry per circuit label.',
            'New work counts each neutral for derating automatically. Adding the first neutral does not require a classification decision. This is a conservative default, not a claim that the NEC requires every neutral to count.',
            'Use CC on the main dashboard to set Counts for derating or Not counted for derating for each existing neutral and for the next neutral added. Match the actual circuit to the quick-count table; do not choose by shared/dedicated wording alone.',
            'Box View circuit pairing such as 1/3/5 records what a neutral serves. It does not automatically change the neutral CCC setting, establish the panel phases, or validate a permitted MWBC.',
          ],
        ),
      ],
      codeRefs: const [
        '2023 NEC',
        'NEC Article 100: Multiwire Branch Circuit',
        'NEC 200.4 / 210.4(A)–(D) / 240.15(B)',
        'NEC 300.3(B) / 300.13(B)',
        'NEC 310.15(E)(1)–(3)',
        'NEC 310.15(F)',
        'NEC Table 310.15(C)(1)',
      ],
      branchLinks: [
        CodeBranchLink(
          label: 'Service & Neutral Sizing',
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                  builder: (_) => const ServiceNeutralSizingCodeScreen())),
        ),
        CodeBranchLink(
          label: 'When is conductor ampacity derating required?',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const AmpacityDeratingCodeScreen(),
            ),
          ),
        ),
      ],
    );

    return CodeTopicScreen(
      topic: topic,
      afterOpeningContent: const CodeExpandableContent(
        heading: 'Quick count: which neutral adds a CCC?',
        child: _NeutralCountReference(),
      ),
    );
  }
}

class _NeutralCountReference extends StatelessWidget {
  const _NeutralCountReference();

  @override
  Widget build(BuildContext context) {
    const rows = [
      ['Circuit group', 'Count N?', 'Total CCC'],
      ['One hot + neutral', 'Yes', '2'],
      ['120/240V: opposite legs + neutral; imbalance only', 'No', '2'],
      ['Wye: TWO phases + neutral, including linear loads', 'Yes', '3'],
      ['Wye: all THREE phases + neutral; imbalance only', 'No', '3'],
      ['Wye: all THREE phases + neutral; mostly nonlinear loads', 'Yes', '4'],
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('One complete circuit group per row. Add all groups in the pipe. '
          'Every neutral still counts for conduit fill.',
          style: TextStyle(color: Colors.white70, fontSize: 14)),
      const SizedBox(height: 10),
      Table(
        key: const ValueKey('neutral-ccc-quick-count'),
        columnWidths: const {
          0: FlexColumnWidth(3), 1: FlexColumnWidth(), 2: FlexColumnWidth(),
        },
        border: TableBorder.all(color: Colors.white38),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          for (var i = 0; i < rows.length; i++)
            TableRow(
              decoration: BoxDecoration(color: i == 0
                  ? const Color(0xFF8B2525) : const Color(0xFF22262A)),
              children: [for (final text in rows[i]) Padding(
                padding: const EdgeInsets.all(8),
                child: Text(text, style: TextStyle(color: Colors.white,
                    fontSize: 14, fontWeight: i == 0
                        ? FontWeight.bold : FontWeight.normal)),
              )],
            ),
        ],
      ),
      const SizedBox(height: 10),
      const Text('If the system, phases or load type are unknown, do not exclude '
          'a neutral just because it is labeled shared. Verify the circuit first.',
          style: TextStyle(color: Colors.white70, fontSize: 14)),
    ]);
  }
}

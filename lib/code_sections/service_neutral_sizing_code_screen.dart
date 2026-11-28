import 'package:flutter/material.dart';
import 'code_topic_screen.dart';
import 'load_calculation_code_screen.dart';
import 'neutral_ccc_code_screen.dart';
import 'grounding_bonding_code_screen.dart';
import 'grounding_electrode_conductor_code_screen.dart';
import 'grounding_conductor_sizing_code_screen.dart';
import 'panelboards_overcurrent_code_screen.dart';

class ServiceNeutralSizingCodeScreen extends StatelessWidget {
  const ServiceNeutralSizingCodeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    void open(Widget page) =>
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
    return CodeTopicScreen(
        topic: CodeTopic(
      id: 'service_neutral_sizing',
      title: 'How do I size the service wires and neutral?',
      shortAnswer:
          'Use the calculated load to select the service rating and hot conductors. Calculate the neutral from the loads that use it, then check its separate minimum size. Neutral, equipment ground and grounding electrode conductors have different jobs.',
      expandSections: const [
        CodeExpandSection(
            heading: 'How does demand become a proposed main breaker?',
            bullets: [
              'For a 120/240 V single-phase dwelling, total demand VA divided by 240 V gives equivalent service amps. Actual calculated leg loading can govern when the loads are uneven.',
              'The main must cover the applicable calculated load and meet the one-family service-disconnect minimum of 100 A. Use applicable standard ratings, equipment ratings and service protection rules; adding up branch-breaker handles is not a service-load calculation.',
            ]),
        CodeExpandSection(
            heading: 'When can the dwelling wire allowance be used?',
            bullets: [
              '310.12 permits qualifying 100–400 A dwelling service or whole-dwelling feeder conductors with ampacity of at least 83% of the service or feeder rating. It is an allowance for the eligible supply, not a reduction in the calculated load or breaker rating.',
              'Other conductors follow ordinary ampacity requirements. Material, terminal temperature, cable restrictions and required correction/adjustment still matter. The calculator’s displayed sizes use its stated 75°C, single-set installation conditions.',
            ]),
        CodeExpandSection(
            heading: 'Which loads count toward the neutral?',
            bullets: [
              '220.61 uses the largest calculated load between the neutral and either hot leg. A confirmed 240 V-only load has no neutral contribution. A 120 V load does; a 120/240 V appliance can also use the neutral.',
              'The calculator reuses entered equipment wiring and planned L1/L2 circuit positions automatically. Missing wiring details retain a full-size neutral until they are resolved. Check proposed circuit distribution against the installation.',
              'Supported household cooking and dryer neutral calculations can use the permitted 70% treatment in 220.61(B)(1). That is not permission to reduce every neutral-connected load by 30%.',
              'Do not subtract equal planned leg totals and conclude the service needs no neutral. Balanced operation and code-calculated neutral demand are different things.',
            ]),
        CodeExpandSection(
            heading: 'Why is there a neutral minimum size check?',
            bullets: [
              'The service neutral also participates in the effective fault-return path at the service. Under 250.24(D), it must meet both its calculated neutral load and the applicable Table 250.102(C)(1) minimum.',
              'The minimum shown is a floor, not a second wire recommendation. Use the selected neutral result, which must satisfy both checks. A smaller calculated load does not automatically permit a wire below that floor.',
            ]),
        CodeExpandSection(
            heading: 'Why can the neutral match the hot wire or the ground?',
            bullets: [
              'A neutral can remain full size because its load requires it, its minimum governs, or equipment wiring information is missing. A reduction is not guaranteed.',
              'The grounding electrode conductor uses a separate Table 250.66 check. Its size can happen to match the neutral, but matching sizes do not make the conductors interchangeable.',
            ]),
        CodeExpandSection(
            heading: 'What changes after the service disconnect?',
            bullets: [
              'At the service disconnect, the main bonding connection joins the service neutral and equipment bonding system. Downstream, keep neutral and equipment grounding paths separate.',
              'The wire-type feeder equipment grounding conductor is selected under 250.122. The grounding electrode conductor connects to the electrode system under 250.66. See the existing Grounding topics for their sizing and connection details.',
            ]),
      ],
      codeRefs: const [
        '2023 NEC 220.61 — Service/feeder neutral demand',
        '230.42; 230.79(C); 230.90; 240.6(A) — Service conductors and protection',
        '310.12; Table 310.16; 110.14(C) — Dwelling allowance and ampacity',
        '250.24(C)/(D); Table 250.102(C)(1) — Service bonding and neutral minimum',
        '250.66; 250.122; 310.15(E) — GEC, EGC and neutral current-carrying status',
      ],
      branchLinks: [
        CodeBranchLink(
            label: 'Dwelling Load Calculations',
            onTap: () => open(const LoadCalculationCodeScreen())),
        CodeBranchLink(
            label: 'When is the neutral current carrying?',
            onTap: () => open(const NeutralCccCodeScreen())),
        CodeBranchLink(
            label: 'Neutral–Ground Bond',
            onTap: () => open(const GroundingBondingCodeScreen())),
        CodeBranchLink(
            label: 'Grounding Electrode Conductor (GEC)',
            onTap: () => open(const GroundingElectrodeConductorCodeScreen())),
        CodeBranchLink(
            label: 'Grounding Conductor Sizing',
            onTap: () => open(const GroundingConductorSizingCodeScreen())),
        CodeBranchLink(
            label: 'Panelboards & Overcurrent Protection',
            onTap: () => open(const PanelboardsOvercurrentCodeScreen())),
      ],
    ));
  }
}

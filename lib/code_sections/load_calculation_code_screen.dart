import 'package:flutter/material.dart';
import 'code_topic_screen.dart';
import 'continuous_load_code_screen.dart';
import 'branch_circuit_load_basics_code_screen.dart';
import 'motor_calculations_code_screen.dart';
import 'panelboards_overcurrent_code_screen.dart';
import 'service_neutral_sizing_code_screen.dart';

/// Shared Code topic, reached from both the Code menu and calculator NEC action.
class LoadCalculationCodeScreen extends StatelessWidget {
  const LoadCalculationCodeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    void open(Widget page) =>
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
    return CodeTopicScreen(
        topic: CodeTopic(
      id: 'dwelling_load_calculation',
      title: 'How is a dwelling service load calculated?',
      shortAnswer:
          'Calculate the dwelling load by category, apply the demand factors allowed for that method, then add the applicable heating/cooling and motor allowances. Service demand is different from the connected load used to plan individual circuits.',
      expandSections: const [
        CodeExpandSection(
            heading: 'What starts the standard-method calculation?',
            bullets: [
              'General lighting and general-use receptacles start with 3 VA per square foot of calculated floor area. Add 1,500 VA for each applicable small-appliance and laundry circuit under 220.52.',
              'Table 220.45 applies dwelling general-load demand: the first 3,000 VA at 100%, the portion above 3,000 through 120,000 VA at 35%, and the remainder at 25%. Keep separately calculated equipment categories separate.',
            ]),
        CodeExpandSection(
            heading: 'When do four appliances count at 75%?',
            bullets: [
              '220.53 permits a 75% demand factor for four or more qualifying appliances on the same dwelling feeder or service. The qualifying appliances are fastened in place and rated at least 500 W or one-quarter horsepower.',
              'Typical examples include a dishwasher, disposer, tank water heater and trash compactor when they meet those conditions. Ranges, dryers, space heating, air conditioning and EV supply equipment are not part of this group.',
              'That reduction belongs to the feeder/service calculation. It does not reduce the appliance’s actual load or automatically allow a smaller branch breaker.',
            ]),
        CodeExpandSection(
            heading: 'Why does a 12 kW range become an 8 kW demand?',
            bullets: [
              'Table 220.55 recognizes that household cooking elements do not all operate at full power together. One ordinary 12 kW household range has an 8 kW demand using Column C. The actual range remains a 12 kW appliance.',
              'Other ratings, appliance combinations and table notes can change cooking demand. Do not use the service subtotal alone to select the stove circuit.',
              'Electric clothes dryers are a separate calculation under 220.54: start with at least 5,000 W (VA) per dryer or its larger nameplate load, then apply the applicable dryer-group demand factor.',
            ]),
        CodeExpandSection(
            heading: 'How are heat pumps and backup heat counted?',
            bullets: [
              'Under the standard method, fixed electric space heating starts at 100% of connected load under 220.51. Compare noncoincident loads under 220.60 only when their operation supports that comparison.',
              'A heat pump supplies both heating and cooling. Its electric backup strips can run with the compressor during heating, so include both when they can operate together. Do not also add the same cooling unit or an already-included blower as another load.',
              'Independent systems may operate together. For circuit planning, distinguish the outdoor unit, indoor air handler and any separately supplied heat kit; they are not necessarily one electrical circuit.',
            ]),
        CodeExpandSection(
            heading: 'Why add an allowance for the largest motor?',
            bullets: [
              'For the applicable several-motor calculation, 430.24 includes an extra 25% of the highest-rated motor calculation current in addition to the loads already counted. Identify the largest applicable motor for each operating case.',
              'Use the proper Article 430 or 440 current basis. The whole appliance’s input amps may include heaters and other components. This service/feeder allowance is separate from selecting a motor breaker or overload protection.',
            ]),
        CodeExpandSection(
            heading: 'How does the optional dwelling method differ?',
            bullets: [
              'For an eligible dwelling, 220.82 applies 100% to the first 10,000 VA of its general-load group and 40% to the remainder. Heating and cooling follow the separate choices in 220.82(C).',
              'Use one complete method. Do not apply the optional percentage to standard-method subtotals that have already received appliance, dryer or cooking demand reductions. The current dwelling calculator uses the 2023 standard method.',
            ]),
        CodeExpandSection(
            heading: 'Why can I enter input watts without power factor?',
            bullets: [
              'Worked dwelling examples can use a stated W = VA assumption. The calculator labels this worksheet assumption when optional power factor is blank; it is not a measurement of equipment power factor or exact operating current.',
              'Use input power rather than cooking output or motor shaft power. Enter known VA, input amps with voltage, or known power factor when available.',
            ]),
        CodeExpandSection(
            heading: 'What does balancing the panel change?',
            bullets: [
              'A panel schedule places connected circuit loads on L1 and L2. In a conventional single-phase panel, both columns alternate legs down the rows; a two-pole circuit occupies two vertical spaces on one side.',
              'The draft proposes positions automatically and uses equal leg allocation for two-pole equipment. Press and hold a circuit to move it; its two poles stay together and the new position is kept. Check the plan against the actual panel and equipment.',
              'Balancing does not apply service demand factors, establish a zero-size neutral, or finish equipment-specific branch protection. Use the separate service/neutral calculation and branch-circuit rules.',
            ]),
      ],
      codeRefs: const [
        '2023 NEC 220.5(C); 220.41; Table 220.45; 220.52 — General load',
        '220.53; 220.54; Table 220.55 and notes — Appliance, dryer and cooking demand',
        '220.50; 220.51; 220.60; 430.24; Article 440 — Motors and HVAC',
        '220.82(A)–(C) — Optional dwelling method; Informative Annex D — Worked examples',
        '408.4(A) — Circuit identification',
      ],
      branchLinks: [
        CodeBranchLink(
            label: 'Service & Neutral Sizing',
            onTap: () => open(const ServiceNeutralSizingCodeScreen())),
        CodeBranchLink(
            label: 'Continuous Load (125% Rule)',
            onTap: () => open(const ContinuousLoadCodeScreen())),
        CodeBranchLink(
            label: 'Branch Circuit Load Basics',
            onTap: () => open(const BranchCircuitLoadBasicsCodeScreen())),
        CodeBranchLink(
            label: 'Motor Calculations',
            onTap: () => open(const MotorCalculationsCodeScreen())),
        CodeBranchLink(
            label: 'Panelboards & Overcurrent Protection',
            onTap: () => open(const PanelboardsOvercurrentCodeScreen())),
      ],
    ));
  }
}

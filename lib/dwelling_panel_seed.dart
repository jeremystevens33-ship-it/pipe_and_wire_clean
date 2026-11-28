import 'dwelling_load_math.dart';
import 'dwelling_cooking_math.dart';
import 'dwelling_hvac_math.dart';
import 'panel_schedule_math.dart';

/// Load groups are a starting list, never proof of the branch circuit layout.
/// Copy connected input ratings, NOT service-demand subtotals or motor extras.
List<PanelCircuit> dwellingPanelSeeds(
    {required DwellingGeneralLoad2023 general,
    required List<DwellingAppliance> appliances,
    required List<DwellingAppliance> dryers,
    required List<DwellingCookingAppliance> cooking,
    required List<DwellingHvacEntry> hvac}) {
  PanelCircuit appliance(String id, DwellingAppliance load,
      {String note = '', int? unit}) {
    final count = unit == null ? load.quantity : 1;
    final connected = load.unitVa * count;
    final rating = load.nameplate;
    final v = rating?.volts;
    // Equipment rated 115/230 V connects to the dwelling's nominal 120/240 V bus.
    // Preserve its entered VA; do not multiply its rated current by a new voltage.
    final nominal = v == 115 || v == 120
        ? 120
        : v == 230 || v == 240
            ? 240
            : null;
    final microwave = load.name.toLowerCase().contains('microwave');
    final microwaveSuggestion = id.startsWith('fixed-') &&
        microwave &&
        count == 1 &&
        nominal == 120 &&
        connected <= 1920;
    final watts = rating?.isWatts == true
        ? rating!.value *
            (rating.basis == ApplianceRatingBasis.kilowatts ? 1000 : 1) *
            count
        : null;
    return PanelCircuit(
        id: id,
        name: unit != null
            ? '${load.name} ${unit + 1}'
            : count == 1
                ? load.name
                : '${load.name} × $count',
        va: connected,
        watts: watts,
        voltage: count == 1 ? nominal : null,
        equipmentVolts: count == 1 ? v : null,
        breaker: microwaveSuggestion ? 20 : null,
        breakerSuggested: microwaveSuggestion,
        assumed: true,
        note: microwaveSuggestion
            ? '20 A dedicated-circuit planning suggestion; verify appliance instructions and circuit protection. $note'
            : count == 1 && nominal != null
                ? 'Equipment rating and voltage copied from the worksheet. $note'
                : 'Enter missing equipment voltage in the appliance entry; split only if this entry represents several circuits. $note');
  }

  final generalCount = (general.lightingVa / 1500).ceil().clamp(1, 60);
  final result = <PanelCircuit>[
    for (var i = 0; i < generalCount; i++)
      PanelCircuit(
          id: 'dwelling-general-$i',
          name: 'General lighting / receptacles ${i + 1}',
          va: general.lightingVa / generalCount,
          voltage: 120,
          breaker: general.lightingVa / generalCount <= 1800 ? 15 : null,
          breakerSuggested: true,
          assumed: true,
          note:
              'Automatic equal allocation of floor-area allowance into planning circuits. Edit to match the actual room circuits; not a verified branch-circuit layout.'),
  ];
  void allowance(String prefix, String name, int count) {
    if (count > 60) {
      result.add(PanelCircuit(
          id: prefix,
          name: '$name group ($count circuits)',
          va: count * 1500.0,
          assumed: true,
          note: '1500 VA allowance per circuit; split into actual circuits.'));
      return;
    }
    for (var i = 0; i < count; i++) {
      result.add(PanelCircuit(
          id: '$prefix-$i',
          name: '$name ${i + 1}',
          va: 1500,
          voltage: 120,
          breaker: 20,
          breakerSuggested: true,
          assumed: true,
          note:
              '1500 VA worksheet allowance; verify the actual connected circuit load and breaker.'));
    }
  }

  allowance('small-appliance', 'Small-appliance circuit',
      general.smallApplianceCircuits);
  allowance('laundry', 'Laundry circuit', general.laundryCircuits);
  void addEquipment(String prefix, DwellingAppliance load, {String note = ''}) {
    if (load.quantity <= 1 || load.quantity > 60) {
      result.add(appliance(prefix, load, note: note));
    } else {
      for (var unit = 0; unit < load.quantity; unit++) {
        result.add(appliance('$prefix-unit-$unit', load,
            unit: unit,
            note:
                'One planned circuit per appliance; adjust for the actual branch layout. $note'));
      }
    }
  }

  for (var i = 0; i < appliances.length; i++) {
    addEquipment('fixed-$i', appliances[i]);
  }
  for (var i = 0; i < dryers.length; i++) {
    addEquipment('dryer-$i', dryers[i]);
  }
  for (var i = 0; i < cooking.length; i++) {
    addEquipment('cooking-$i', cooking[i].load);
  }
  for (var i = 0; i < hvac.length; i++) {
    addEquipment('hvac-$i', hvac[i].load, note: hvac[i].use.label);
  }
  return result;
}

/// Editable teaching assumptions, not code allowances or universal nameplates.
/// VA is used so motor/input apparent power is not confused with output watts.
class DwellingApplianceChoice {
  const DwellingApplianceChoice(this.name, this.exampleVa);
  final String name;
  final double exampleVa;
}

const dwellingApplianceChoices = [
  DwellingApplianceChoice('Dishwasher', 1500),
  // Example: 120 V x 6.3 A (InSinkErator Badger 5 specification).
  DwellingApplianceChoice('Disposer', 756),
  // Example resistive, non-simultaneous electric tank water heater.
  DwellingApplianceChoice('Electric tank water heater', 4500),
  DwellingApplianceChoice('Built-in microwave', 1800),
  DwellingApplianceChoice('Trash compactor', 960),
];

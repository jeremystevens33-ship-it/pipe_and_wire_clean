/// Touch choices and future voice matching share these material definitions.
class MaterialChoice {
  const MaterialChoice(this.category, this.name,
      {this.units = const ['each'],
      this.sizeKind = 'inches',
      this.family,
      this.variant,
      this.quickSizes = const [],
      this.defaultSize = ''});
  final String category;
  final String name;
  final List<String> units;
  final String sizeKind;
  final String? family, variant;
  final List<String> quickSizes;
  final String defaultSize;

  MaterialChoice withSize(String size) => MaterialChoice(category, name,
      units: units,
      sizeKind: sizeKind,
      family: family,
      variant: variant,
      quickSizes: quickSizes,
      defaultSize: size);

  String get buttonLabel {
    if (category == 'Fasteners' && name == 'Screws') return 'Screws / bolts';
    if (category == 'Devices' && name == 'GFCI receptacle') return 'GFCI';
    if (category == 'Supports' && name == 'Conduit hanger')
      return 'Conduit hanger';
    if (category == 'Supports' && name == 'Cable to rod clip')
      return 'CADDY K clips';
    final clean = splitMaterialName(category, name).name;
    final suffix = switch (category) {
      'Connectors' => r'\s+(?:connectors?|fittings?)$',
      'Couplings' => r'\s+(?:couplings?|fittings?)$',
      'Straps' => r'\s+straps?$',
      'Pipe' => r'\s+(?:pipe|conduit)$',
      _ => null,
    };
    return suffix == null
        ? clean
        : clean.replaceFirst(RegExp(suffix, caseSensitive: false), '');
  }

  Map<String, dynamic> toJson() => {
        'category': category,
        'name': name,
        'units': units,
        'sizeKind': sizeKind,
        'family': family,
        'variant': variant,
        'quickSizes': quickSizes,
        'defaultSize': defaultSize,
      };
  factory MaterialChoice.fromJson(Map<String, dynamic> json) => MaterialChoice(
        json['category'] as String,
        json['name'] as String,
        units: List<String>.from(json['units'] as List),
        sizeKind: json['sizeKind'] as String,
        family: json['family'] as String?,
        variant: json['variant'] as String?,
        quickSizes: List<String>.from(json['quickSizes'] as List? ?? []),
        defaultSize: json['defaultSize'] as String? ?? '',
      );
  String get identity =>
      '${category.trim().toLowerCase()}|${splitMaterialName(category, name).name.toLowerCase()}';
}

/// Familiar box labels without changing stored material identities.
String materialDisplayName(String category, String name) {
  if (category == 'Supports' && name == 'Conduit hanger')
    return 'Conduit hanger (mini)';
  if (category == 'Fasteners' && name == 'Screws') return 'Screws / bolts';
  if (category == 'Boxes' &&
      RegExp(r'^4(?:-11/16)?-inch square box(?: shallow| deep)?$',
              caseSensitive: false)
          .hasMatch(name)) {
    final lower = name.toLowerCase();
    final family = lower.startsWith('4-11/16') ? '5S' : '4S';
    final depth = lower.endsWith('deep')
        ? ' Deep'
        : lower.endsWith('shallow')
            ? ' Shallow'
            : '';
    return '$family$depth box';
  }
  return name;
}

class MaterialNameParts {
  const MaterialNameParts(this.name, this.size);
  final String name, size;
}

/// Only fitting/conduit categories have a separate inch-size selection. Keep
/// sized box names, wire gauges, and other product descriptions intact.
MaterialNameParts splitMaterialName(String category, String input) {
  var name = input.trim();
  if (!['Pipe', 'Connectors', 'Couplings', 'Straps', 'Prefab bends', 'Supports']
      .contains(category)) {
    return MaterialNameParts(name, '');
  }
  name = normalizeSpokenInchPhrase(name);
  final prefix = RegExp(
          r'^((?:(?:one|two) and (?:a|one) (?:half|quarter)|(?:one|three|five|seven)[ -]eighths?|three[ -]quarters?|(?:one |a )?half|(?:one |a )?quarter|\d+(?:[ -]\d+/\d+|/\d+|\.\d+)?)\s*[- ]?\s*(?:inches|inch|in\b|"|″))\s*[- ]*',
          caseSensitive: false)
      .firstMatch(name);
  String size = '';
  if (prefix != null && prefix.end < name.length) {
    size = formatMaterialInches(prefix.group(1)!);
    name = name.substring(prefix.end).trim();
  }
  final noun = switch (category) {
    'Connectors' => 'connector',
    'Couplings' => 'coupling',
    'Straps' => 'strap',
    _ => null
  };
  if (noun != null) {
    name = name.replaceFirst(
        RegExp('\\s+${noun}s\$', caseSensitive: false), ' $noun');
    name = name.replaceFirst(
        RegExp(r'\s+fittings?$', caseSensitive: false), ' $noun');
  }
  if (name.isNotEmpty) name = '${name[0].toUpperCase()}${name.substring(1)}';
  return MaterialNameParts(name, size);
}

const materialChoices = [
  MaterialChoice('Pipe', 'EMT', units: ['feet', 'sticks']),
  MaterialChoice('Pipe', 'Rigid', units: ['feet', 'sticks']),
  MaterialChoice('Pipe', 'IMC', units: ['feet', 'sticks']),
  MaterialChoice('Pipe', 'PVC', units: ['feet', 'sticks']),
  MaterialChoice('Pipe', 'Flex', units: ['feet', 'rolls']),
  MaterialChoice('Pipe', 'Liquidtight flex', units: ['feet', 'rolls']),
  MaterialChoice('Connectors', 'EMT connector',
      family: 'EMT', variant: 'Type not specified'),
  MaterialChoice('Connectors', 'EMT set screw connector',
      family: 'EMT', variant: 'Set screw'),
  MaterialChoice('Connectors', 'EMT compression connector',
      family: 'EMT', variant: 'Compression'),
  MaterialChoice('Connectors', 'Rigid connector',
      family: 'Rigid', variant: 'Type not specified'),
  MaterialChoice('Connectors', 'Rigid Myers hub',
      family: 'Rigid', variant: 'Myers hub'),
  MaterialChoice('Connectors', 'Rigid three-piece connector',
      family: 'Rigid', variant: 'Three-piece'),
  MaterialChoice('Connectors', 'Rigid threadless connector',
      family: 'Rigid', variant: 'Threadless'),
  MaterialChoice('Connectors', 'PVC connector',
      family: 'PVC', variant: 'Type not specified'),
  MaterialChoice('Connectors', 'PVC male adapter',
      family: 'PVC', variant: 'MA'),
  MaterialChoice('Connectors', 'PVC female adapter',
      family: 'PVC', variant: 'FA'),
  MaterialChoice('Connectors', 'Flex connector'),
  MaterialChoice('Connectors', 'Liquid-tight connector',
      family: 'Liquid-tight', variant: 'Straight'),
  MaterialChoice('Connectors', 'Liquid-tight 90-degree connector',
      family: 'Liquid-tight', variant: '90°'),
  MaterialChoice('Connectors', 'MC connector',
      family: 'MC',
      variant: 'Straight',
      quickSizes: ['3/8"', '1/2"', '3/4"', '1"']),
  MaterialChoice('Connectors', 'MC 90-degree connector',
      family: 'MC', variant: '90°', quickSizes: ['3/8"', '1/2"', '3/4"', '1"']),
  MaterialChoice('Connectors', 'Duplex MC connector',
      family: 'MC', variant: 'Duplex', quickSizes: ['3/8"', '1/2"', '3/4"']),
  MaterialChoice('Couplings', 'EMT coupling',
      family: 'EMT', variant: 'Type not specified'),
  MaterialChoice('Couplings', 'EMT set screw coupling',
      family: 'EMT', variant: 'Set screw'),
  MaterialChoice('Couplings', 'EMT compression coupling',
      family: 'EMT', variant: 'Compression'),
  MaterialChoice('Couplings', 'Rigid coupling',
      family: 'Rigid', variant: 'Standard'),
  MaterialChoice('Couplings', 'Rigid three-piece coupling',
      family: 'Rigid', variant: 'Three-piece'),
  MaterialChoice('Couplings', 'Rigid threadless coupling',
      family: 'Rigid', variant: 'Threadless'),
  MaterialChoice('Couplings', 'PVC coupling'),
  MaterialChoice('Couplings', 'Flex coupling'),
  MaterialChoice('Couplings', 'Liquid-tight coupling'),
  MaterialChoice('Couplings', 'EMT-to-flex coupling'),
  MaterialChoice('Couplings', 'EMT-to-rigid coupling'),
  MaterialChoice('Couplings', 'Expansion coupling'),
  MaterialChoice('Prefab bends', 'EMT 11.25-degree bend',
      family: 'EMT', variant: '11.25°'),
  MaterialChoice('Prefab bends', 'EMT 15-degree bend',
      family: 'EMT', variant: '15°'),
  MaterialChoice('Prefab bends', 'EMT 22.5-degree bend',
      family: 'EMT', variant: '22.5°'),
  MaterialChoice('Prefab bends', 'EMT 30-degree bend',
      family: 'EMT', variant: '30°'),
  MaterialChoice('Prefab bends', 'EMT 45-degree bend',
      family: 'EMT', variant: '45°'),
  MaterialChoice('Prefab bends', 'EMT 90-degree bend',
      family: 'EMT', variant: '90°'),
  MaterialChoice('Prefab bends', 'Rigid 11.25-degree bend',
      family: 'Rigid', variant: '11.25°'),
  MaterialChoice('Prefab bends', 'Rigid 15-degree bend',
      family: 'Rigid', variant: '15°'),
  MaterialChoice('Prefab bends', 'Rigid 22.5-degree bend',
      family: 'Rigid', variant: '22.5°'),
  MaterialChoice('Prefab bends', 'Rigid 30-degree bend',
      family: 'Rigid', variant: '30°'),
  MaterialChoice('Prefab bends', 'Rigid 45-degree bend',
      family: 'Rigid', variant: '45°'),
  MaterialChoice('Prefab bends', 'Rigid 90-degree bend',
      family: 'Rigid', variant: '90°'),
  MaterialChoice('Prefab bends', 'PVC 11.25-degree bend',
      family: 'PVC', variant: '11.25°'),
  MaterialChoice('Prefab bends', 'PVC 15-degree bend',
      family: 'PVC', variant: '15°'),
  MaterialChoice('Prefab bends', 'PVC 22.5-degree bend',
      family: 'PVC', variant: '22.5°'),
  MaterialChoice('Prefab bends', 'PVC 30-degree bend',
      family: 'PVC', variant: '30°'),
  MaterialChoice('Prefab bends', 'PVC 45-degree bend',
      family: 'PVC', variant: '45°'),
  MaterialChoice('Prefab bends', 'PVC 90-degree bend',
      family: 'PVC', variant: '90°'),
  MaterialChoice('Straps', 'One-hole strap'),
  MaterialChoice('Straps', 'Two-hole strap'),
  MaterialChoice('Straps', 'Unistrut strap',
      family: 'Strut straps', variant: 'Type not specified'),
  MaterialChoice('Straps', 'Thin-wall strut strap',
      family: 'Strut straps', variant: 'T.W.'),
  MaterialChoice('Straps', 'Standard strut strap',
      family: 'Strut straps', variant: 'STD'),
  MaterialChoice('Supports', 'Unistrut',
      units: ['feet', 'sticks'], quickSizes: ['7/8"', '1 5/8"']),
  MaterialChoice('Supports', 'Beam clamp', quickSizes: rodSizes),
  MaterialChoice('Supports', 'Conduit to beam clamp', quickSizes: inchSizes),
  MaterialChoice('Supports', 'Spring nut', quickSizes: rodSizes),
  MaterialChoice('Supports', 'Channel nut', quickSizes: rodSizes),
  MaterialChoice('Supports', 'Rod coupling', quickSizes: rodSizes),
  MaterialChoice('Supports', 'One-hole strut 90 bracket',
      family: 'Strut brackets', variant: 'One-hole 90', sizeKind: 'text'),
  MaterialChoice('Supports', 'Two-hole strut 90 bracket',
      family: 'Strut brackets', variant: 'Two-hole 90', sizeKind: 'text'),
  MaterialChoice('Supports', 'Strut 45 bracket',
      family: 'Strut brackets', variant: '45°', sizeKind: 'text'),
  MaterialChoice('Supports', 'Conduit hanger', quickSizes: inchSizes),
  MaterialChoice('Supports', 'Cable to rod clip',
      sizeKind: 'text', quickSizes: ['KX', 'K8', 'K12', 'K16', 'K20']),
  MaterialChoice('Supports', 'TSGB support bracket',
      family: 'Stud brackets',
      variant: 'TSGB',
      sizeKind: 'text',
      quickSizes: ['TSGB16', 'TSGB1624', 'TSGB24', 'TSGB1624S']),
  MaterialChoice('Supports', 'Sliding box bracket',
      family: 'Stud brackets',
      variant: 'Sliding box bracket',
      sizeKind: 'text',
      quickSizes: ['TSRBS1625', 'TB1624HD']),
  MaterialChoice('Supports', 'Box mount glider clip',
      family: 'Stud brackets',
      variant: 'Glider clip',
      sizeKind: 'text',
      quickSizes: ['TSGLDR1', 'TSGLDR2']),
  MaterialChoice('Wire', 'THHN / THWN-2',
      units: ['feet', 'rolls'], sizeKind: 'gauge'),
  MaterialChoice('Wire', 'XHHW-2', units: ['feet', 'rolls'], sizeKind: 'gauge'),
  MaterialChoice('Wire', 'Wire', units: ['feet', 'rolls'], sizeKind: 'gauge'),
  MaterialChoice('Wire', 'MC cable',
      units: ['feet', 'rolls'],
      sizeKind: 'text',
      family: 'Cable',
      variant: 'MC',
      quickSizes: cableSizes),
  MaterialChoice('Wire', 'AC cable',
      units: ['feet', 'rolls'],
      sizeKind: 'text',
      family: 'Cable',
      variant: 'AC',
      quickSizes: cableSizes),
  MaterialChoice('Wire', 'NM-B cable',
      units: ['feet', 'rolls'],
      sizeKind: 'text',
      family: 'Cable',
      variant: 'NM-B',
      quickSizes: cableSizes),
  MaterialChoice('Wire', 'UF-B cable',
      units: ['feet', 'rolls'],
      sizeKind: 'text',
      family: 'Cable',
      variant: 'UF-B',
      quickSizes: cableSizes),
  MaterialChoice('Ground Pigtails', 'Ground pigtail',
      sizeKind: 'gauge', quickSizes: ['#12 AWG', '#14 AWG']),
  MaterialChoice('Grounding & Bonding', 'Ground screw',
      sizeKind: 'text', quickSizes: ['10-32']),
  MaterialChoice('Grounding & Bonding', 'Ground lug',
      sizeKind: 'gauge', quickSizes: wireSizes),
  MaterialChoice('Grounding & Bonding', 'Ground clamp', quickSizes: inchSizes),
  MaterialChoice('Grounding & Bonding', 'Bonding bushing',
      quickSizes: inchSizes),
  MaterialChoice('Grounding & Bonding', 'Bonding jumper',
      sizeKind: 'gauge', quickSizes: wireSizes),
  MaterialChoice('Wire Connectors', 'Wire nuts',
      sizeKind: 'text',
      quickSizes: ['Yellow', 'Red', 'Orange', 'Blue', 'Gray']),
  MaterialChoice('Wire Connectors', 'Wago',
      sizeKind: 'text', quickSizes: ['2-port', '3-port', '5-port', '8-port']),
  MaterialChoice('Wire Connectors', 'Polaris',
      sizeKind: 'text', quickSizes: ['2-port', '3-port', '4-port', '6-port']),
  MaterialChoice('Wire Connectors', 'Split bolt',
      sizeKind: 'gauge', quickSizes: [...wireSizes, ...largeWireSizes]),
  MaterialChoice('Wire Connectors', 'Compression lug',
      sizeKind: 'gauge', quickSizes: [...wireSizes, ...largeWireSizes]),
  MaterialChoice('Boxes', '4-inch square box',
      sizeKind: 'fixed', family: '4S', variant: 'Depth not specified'),
  MaterialChoice('Boxes', '4-inch square box shallow',
      sizeKind: 'fixed', family: '4S', variant: 'Shallow'),
  MaterialChoice('Boxes', '4-inch square box deep',
      sizeKind: 'fixed', family: '4S', variant: 'Deep'),
  MaterialChoice('Boxes', '4-11/16-inch square box',
      sizeKind: 'fixed', family: '5S', variant: 'Depth not specified'),
  MaterialChoice('Boxes', '4-11/16-inch square box shallow',
      sizeKind: 'fixed', family: '5S', variant: 'Shallow'),
  MaterialChoice('Boxes', '4-11/16-inch square box deep',
      sizeKind: 'fixed', family: '5S', variant: 'Deep'),
  MaterialChoice('Boxes', 'Junction box', sizeKind: 'text'),
  MaterialChoice('Boxes', '4/O box',
      sizeKind: 'fixed', family: '4/O', variant: 'Depth not specified'),
  MaterialChoice('Boxes', '4/O shallow box',
      sizeKind: 'fixed', family: '4/O', variant: 'Shallow'),
  MaterialChoice('Boxes', '4/O deep box',
      sizeKind: 'fixed', family: '4/O', variant: 'Deep'),
  MaterialChoice('Boxes', 'EA box',
      sizeKind: 'inches', quickSizes: ['2 1/8"', '1 1/2"']),
  MaterialChoice('Boxes', '4S extension box',
      family: 'Extension box',
      variant: '4S extension',
      sizeKind: 'inches',
      quickSizes: ['1 1/2"', '2 1/8"']),
  MaterialChoice('Boxes', '5S extension box',
      family: 'Extension box',
      variant: '5S extension',
      sizeKind: 'inches',
      quickSizes: ['1 1/2"', '2 1/8"']),
  MaterialChoice('Boxes', '4/O extension box',
      family: 'Extension box',
      variant: '4/O extension',
      sizeKind: 'inches',
      quickSizes: ['1 1/2"']),
  MaterialChoice('Boxes', 'Handy box', sizeKind: 'text'),
  MaterialChoice('Boxes', 'Pull box', sizeKind: 'text'),
  MaterialChoice('Boxes', 'Weatherproof box', sizeKind: 'text'),
  MaterialChoice('Box Covers', 'Blank cover',
      sizeKind: 'text', quickSizes: boxCoverSizes),
  MaterialChoice('Box Covers', 'Mud ring',
      sizeKind: 'text', quickSizes: boxCoverSizes),
  MaterialChoice('Box Covers', 'Raised cover',
      sizeKind: 'text', quickSizes: boxCoverSizes),
  MaterialChoice('Box Covers', 'Device cover',
      sizeKind: 'text', quickSizes: boxCoverSizes),
  MaterialChoice('Box Covers', 'Extension ring',
      sizeKind: 'text', quickSizes: boxCoverSizes),
  MaterialChoice('Devices', 'Receptacle',
      sizeKind: 'text', quickSizes: ['15 A', '20 A', '30 A', '50 A']),
  MaterialChoice('Devices', 'GFCI receptacle',
      sizeKind: 'text', quickSizes: ['15 A', '20 A']),
  MaterialChoice('Devices', 'Switch',
      sizeKind: 'text', quickSizes: ['Single pole', '3-way', '4-way']),
  MaterialChoice('Washers & Bushings', 'Insulating bushing',
      quickSizes: inchSizes),
  MaterialChoice('Washers & Bushings', 'Reducing washer',
      sizeKind: 'text', quickSizes: inchSizes),
  MaterialChoice('Washers & Bushings', 'Reducing bushing',
      sizeKind: 'text', quickSizes: inchSizes),
  MaterialChoice('Fittings', 'Chase nipple', quickSizes: inchSizes),
  MaterialChoice('Fittings', 'Conduit body',
      sizeKind: 'text', quickSizes: ['LB', 'LL', 'LR', 'T', 'C']),
  MaterialChoice('Lights', 'LED fixture', sizeKind: 'text'),
  MaterialChoice('Lights', 'Exit sign', sizeKind: 'text'),
  MaterialChoice('Anchors', 'Drywall anchor',
      sizeKind: 'text', quickSizes: ['#6', '#8', '#10', '#12', '1/4"']),
  MaterialChoice('Anchors', 'Concrete anchor',
      quickSizes: ['3/16"', '1/4"', '5/16"']),
  MaterialChoice('Anchors', 'Drop-in anchor', quickSizes: rodSizes),
  MaterialChoice('Anchors', 'Wedge anchor', quickSizes: rodSizes),
  MaterialChoice('Fasteners', 'Concrete screw',
      quickSizes: ['3/16"', '1/4"', '3/8"']),
  MaterialChoice('Fasteners', 'Toggle bolt', quickSizes: rodSizes),
  MaterialChoice('Washers & Bushings', 'Lock ring', quickSizes: inchSizes),
  MaterialChoice('Fasteners', 'Screws', sizeKind: 'text', quickSizes: [
    '6-32',
    '8-32',
    '10-32',
    '12-24',
    '1/4-20',
    '5/16"',
    '3/8"',
    '1/2"',
    '5/8"',
    '3/4"',
    '1"'
  ]),
  MaterialChoice('Washers & Bushings', 'Washers',
      family: 'Washers',
      variant: 'Type not specified',
      quickSizes: ['1/4"', '3/8"']),
  MaterialChoice('Washers & Bushings', 'Flat washer',
      family: 'Washers', variant: 'Flat', quickSizes: ['1/4"', '3/8"']),
  MaterialChoice('Washers & Bushings', 'Fender washer',
      family: 'Washers', variant: 'Fender', quickSizes: ['1/4"', '3/8"']),
  MaterialChoice('Washers & Bushings', 'Square washer',
      family: 'Washers', variant: 'Square', quickSizes: ['1/4"', '3/8"']),
  MaterialChoice('Fasteners', 'Nuts', quickSizes: [
    '1/4"',
    '5/16"',
    '3/8"',
    '7/16"',
    '1/2"',
    '5/8"',
    '3/4"',
    '7/8"',
    '1"'
  ]),
  MaterialChoice('Fasteners', 'Threaded rod',
      units: ['feet', 'sticks'], quickSizes: ['1/4"', '3/8"', '1/2"']),
  MaterialChoice('Custom', 'Ceiling occupancy sensor',
      sizeKind: 'text', family: 'Lighting Controls', variant: 'Ceiling sensor'),
  MaterialChoice('Custom', 'Wall occupancy sensor',
      sizeKind: 'text', family: 'Lighting Controls', variant: 'Wall sensor'),
  MaterialChoice('Custom', 'Power pack',
      sizeKind: 'text', family: 'Lighting Controls', variant: 'Power pack'),
  MaterialChoice('Custom', 'Wall occupancy sensor switch',
      sizeKind: 'text',
      family: 'Lighting Controls',
      variant: 'Wall sensor switch'),
  MaterialChoice('Custom', 'CAT6 cable',
      units: ['feet', 'rolls'], sizeKind: 'text'),
  MaterialChoice('Custom', 'CAT6 connector', sizeKind: 'text'),
];

const materialCategories = [
  'Pipe',
  'Connectors',
  'Couplings',
  'Prefab bends',
  'Straps',
  'Supports',
  'Wire',
  'Boxes',
  'Lights',
  'Ground Pigtails',
  'Fasteners',
  'Anchors',
  'Washers & Bushings',
  'Grounding & Bonding',
  'Wire Connectors',
  'Box Covers',
  'Devices',
  'Fittings',
  'Custom',
];
const rodSizes = ['1/4"', '3/8"', '1/2"', '5/8"', '3/4"', '1"'];
const cableSizes = [
  '14-2',
  '14-3',
  '12-2',
  '12-3',
  '10-2',
  '10-3',
  '8-2',
  '8-3',
  '6-2',
  '6-3'
];
const boxCoverSizes = ['4S', '5S', '4/O', '1-gang', '2-gang'];
const inchSizes = [
  '1/2"',
  '3/4"',
  '1"',
  '1 1/4"',
  '1 1/2"',
  '2"',
  '2 1/2"',
  '3"',
  '4"'
];
const wireSizes = [
  '#18 AWG',
  '#16 AWG',
  '#14 AWG',
  '#12 AWG',
  '#10 AWG',
  '#8 AWG',
  '#6 AWG',
  '#4 AWG',
  '#3 AWG',
  '#2 AWG',
  '#1 AWG',
  '1/0 AWG',
];
const largeWireSizes = [
  '2/0 AWG',
  '3/0 AWG',
  '4/0 AWG',
  '250 kcmil',
  '300 kcmil',
  '350 kcmil',
  '400 kcmil',
  '500 kcmil',
  '600 kcmil',
  '750 kcmil',
  '1000 kcmil'
];
const wireTypes = [
  'THHN / THWN-2',
  'THHN',
  'THWN-2',
  'XHHW-2',
  'THW-2',
  'RHW-2',
  'RHH',
  'USE-2',
  'MTW',
  'Other'
];

/// Only call this for inch-size fields; quantities, wire gauges and notes
/// must not acquire inch marks. Unknown descriptions remain verbatim.
String normalizeSpokenInchPhrase(String input) => input
    .replaceAllMapped(
        RegExp(r'\b(one|two)[ -]+and[ -]+(?:an?|one)[ -]+eighth(?=\s+inch)',
            caseSensitive: false),
        (match) => '${match[1]!.toLowerCase() == 'one' ? '1' : '2'} 1/8')
    .replaceAllMapped(
        RegExp(
            r'\b(?:(?:an?|one)[ -]+)?inch(?:es)?[ -]+and[ -]+(?:(?:a|one)[ -]+)?(half|quarter)\b',
            caseSensitive: false),
        (match) => 'one and a ${match[1]} inch');

/// Convert explicit inch measurements inside narrative text, leaving other
/// numbers (counts, dates, gauges) alone.
String formatInchMeasurements(String input) =>
    normalizeSpokenInchPhrase(input).replaceAllMapped(
        RegExp(
            r'\b((?:one|two)[ -]+and[ -]+(?:a|one)[ -]+(?:half|quarter)|(?:one|three|five|seven)[ -]eighths?|three[ -]quarters?|(?:a |one )?half|(?:a |one )?quarter|one|two|three|four|five|six|seven|eight|nine|ten|\d+(?:[ -]\d+/\d+|/\d+|\.\d+)?)\s*[- ]?\s*(?:inches|inch|in\b|"|″)',
            caseSensitive: false),
        (match) => formatMaterialInches(match[0]!));

String formatMaterialInches(String input) {
  var value = normalizeSpokenInchPhrase(input)
      .trim()
      .toLowerCase()
      .replaceAll('″', '"')
      .replaceAll('½', '1/2')
      .replaceAll('¼', '1/4')
      .replaceAll('¾', '3/4');
  value = value
      .replaceAll(RegExp(r'\s*(inches|inch|in\.|in|")$'), '')
      .replaceFirst(RegExp(r'[-\s]+$'), '')
      .trim();
  final words = value.replaceAll('-', ' ').replaceAll(RegExp(r'\s+'), ' ');
  const spoken = {
    'one eighth': '1/8',
    'one eighths': '1/8',
    'three eighth': '3/8',
    'three eighths': '3/8',
    'five eighth': '5/8',
    'five eighths': '5/8',
    'seven eighth': '7/8',
    'seven eighths': '7/8',
    'half': '1/2',
    'a half': '1/2',
    'one half': '1/2',
    'quarter': '1/4',
    'a quarter': '1/4',
    'one quarter': '1/4',
    'three quarter': '3/4',
    'three quarters': '3/4',
    'one': '1',
    'two': '2',
    'three': '3',
    'four': '4',
    'five': '5',
    'six': '6',
    'seven': '7',
    'eight': '8',
    'nine': '9',
    'ten': '10',
    'one and a quarter': '1 1/4',
    'one and one quarter': '1 1/4',
    'one and a half': '1 1/2',
    'one and one half': '1 1/2',
    'two and a half': '2 1/2',
    'two and one half': '2 1/2',
  };
  value = spoken[words] ?? value;
  value = value.replaceAll(RegExp(r'(?<=\d)-(?=\d+/)'), ' ');
  if (RegExp(r'^\d+(?: \d+/\d+|/\d+)?$').hasMatch(value)) return '$value"';
  final decimal = double.tryParse(value);
  if (decimal != null && decimal > 0) {
    final eighths = (decimal * 8).round();
    if ((decimal * 8 - eighths).abs() < 0.000001) {
      final whole = eighths ~/ 8;
      final remainder = eighths % 8;
      if (remainder == 0) return '$whole"';
      var numerator = remainder;
      var denominator = 8;
      while (numerator.isEven && denominator.isEven) {
        numerator ~/= 2;
        denominator ~/= 2;
      }
      return '${whole == 0 ? '' : '$whole '}$numerator/$denominator"';
    }
    return '$value"';
  }
  return input.trim();
}

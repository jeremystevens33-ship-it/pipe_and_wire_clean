import 'dart:math' as math;

enum DwellingWireMaterial { copper, aluminum }

enum DwellingWirePath { service, feeder }

enum DwellingElectrode { table, rodsOnly, concreteOnly }

const dwellingMainRatings = [
  100,
  110,
  125,
  150,
  175,
  200,
  225,
  250,
  300,
  350,
  400
];

class DwellingDesignOptions {
  const DwellingDesignOptions(
      {this.material = DwellingWireMaterial.copper,
      this.path = DwellingWirePath.service,
      this.dwellingAllowance = false,
      this.calculateNeutral = true,
      this.electrode = DwellingElectrode.table,
      this.mainOverride = 0,
      this.highestLeg = '',
      this.neutralCurrent = ''});
  final DwellingWireMaterial material;
  final DwellingWirePath path;
  final bool dwellingAllowance, calculateNeutral;
  final DwellingElectrode electrode;
  final int mainOverride;
  final String highestLeg, neutralCurrent;
  DwellingDesignOptions copyWith(
          {DwellingWireMaterial? material,
          DwellingWirePath? path,
          bool? dwellingAllowance,
          bool? calculateNeutral,
          DwellingElectrode? electrode,
          int? mainOverride,
          String? highestLeg,
          String? neutralCurrent}) =>
      DwellingDesignOptions(
          material: material ?? this.material,
          path: path ?? this.path,
          dwellingAllowance: dwellingAllowance ?? this.dwellingAllowance,
          calculateNeutral: calculateNeutral ?? this.calculateNeutral,
          electrode: electrode ?? this.electrode,
          mainOverride: mainOverride ?? this.mainOverride,
          highestLeg: highestLeg ?? this.highestLeg,
          neutralCurrent: neutralCurrent ?? this.neutralCurrent);
  Map<String, dynamic> toJson() => {
        'material': material.name,
        'path': path.name,
        'dwellingAllowance': dwellingAllowance,
        'calculateNeutral': calculateNeutral,
        'electrode': electrode.name,
        'mainOverride': mainOverride,
        'highestLeg': highestLeg,
        'neutralCurrent': neutralCurrent
      };
  factory DwellingDesignOptions.fromJson(Map<String, dynamic> data) {
    final rating = data['mainOverride'] as int;
    if (rating != 0 && !dwellingMainRatings.contains(rating)) {
      throw const FormatException('Unsupported main rating.');
    }
    return DwellingDesignOptions(
        material:
            DwellingWireMaterial.values.byName(data['material'] as String),
        path: DwellingWirePath.values.byName(data['path'] as String),
        dwellingAllowance: data['dwellingAllowance'] as bool,
        calculateNeutral: data['calculateNeutral'] as bool? ?? false,
        electrode: DwellingElectrode.values.byName(data['electrode'] as String),
        mainOverride: rating,
        highestLeg: data['highestLeg'] as String,
        neutralCurrent: data['neutralCurrent'] as String);
  }
}

class DwellingWire {
  const DwellingWire(this.size, this.cmil, this.copper75, this.aluminum75);
  final String size;
  final double cmil;
  final int copper75, aluminum75;
  int ampacity(DwellingWireMaterial material) =>
      material == DwellingWireMaterial.copper ? copper75 : aluminum75;
}

/// 75°C Table 310.16 baseline, one set, 30°C ambient, <=3 CCC, no correction,
/// adjustment or voltage-drop upsizing. Does not reuse the legacy feeder table.
const dwellingWireTable = [
  DwellingWire('8 AWG', 16510, 50, 40),
  DwellingWire('6 AWG', 26240, 65, 50),
  DwellingWire('4 AWG', 41740, 85, 65),
  DwellingWire('3 AWG', 52620, 100, 75),
  DwellingWire('2 AWG', 66360, 115, 90),
  DwellingWire('1 AWG', 83690, 130, 100),
  DwellingWire('1/0 AWG', 105600, 150, 120),
  DwellingWire('2/0 AWG', 133100, 175, 135),
  DwellingWire('3/0 AWG', 167800, 200, 155),
  DwellingWire('4/0 AWG', 211600, 230, 180),
  DwellingWire('250 kcmil', 250000, 255, 205),
  DwellingWire('300 kcmil', 300000, 285, 230),
  DwellingWire('350 kcmil', 350000, 310, 250),
  DwellingWire('400 kcmil', 400000, 335, 270),
  DwellingWire('500 kcmil', 500000, 380, 310),
  DwellingWire('600 kcmil', 600000, 420, 340),
  DwellingWire('700 kcmil', 700000, 460, 375),
  DwellingWire('750 kcmil', 750000, 475, 385),
  DwellingWire('800 kcmil', 800000, 490, 395),
  DwellingWire('900 kcmil', 900000, 520, 425),
  DwellingWire('1000 kcmil', 1000000, 545, 445),
];

class DwellingDesign2023 {
  DwellingDesign2023({required this.demandVa, required this.options}) {
    if (!demandVa.isFinite || demandVa <= 0) {
      throw ArgumentError('Enter valid demand.');
    }
    final leg = _optionalCurrent(options.highestLeg);
    final neutral = _optionalCurrent(options.neutralCurrent);
    if (leg != null && leg < demandVa / 240) {
      throw ArgumentError(
          'The highest leg cannot be below the 240 V equivalent average.');
    }
    if (leg != null && neutral != null && neutral > leg) {
      throw ArgumentError(
          'The calculated neutral current cannot exceed the highest leg current.');
    }
    if (options.mainOverride != 0 &&
        !dwellingMainRatings.contains(options.mainOverride)) {
      throw ArgumentError('Choose a supported main rating.');
    }
    if (mainAmps < requiredAmps) {
      throw ArgumentError(
          'Selected main is below the required design current.');
    }
  }
  final double demandVa;
  final DwellingDesignOptions options;
  double? _optionalCurrent(String text) {
    if (text.trim().isEmpty) return null;
    final value = double.tryParse(text.trim());
    if (value == null || !value.isFinite || value <= 0) {
      throw ArgumentError(
          'Known leg/neutral currents must be positive finite amperes, or leave blank.');
    }
    return value;
  }

  double get requiredAmps => math.max(
      demandVa / 240,
      math.max(_optionalCurrent(options.highestLeg) ?? 0,
          _optionalCurrent(options.neutralCurrent) ?? 0));
  int get mainAmps {
    if (options.mainOverride != 0) return options.mainOverride;
    for (final rating in dwellingMainRatings) {
      if (rating >= requiredAmps) return rating;
    }
    throw ArgumentError('Above 400 A: larger-service design required.');
  }

  DwellingWire _wireFor(double amps) => dwellingWireTable.firstWhere(
      (wire) => wire.ampacity(options.material) >= amps,
      orElse: () =>
          throw ArgumentError('No supported single-conductor result.'));
  double get hotAmpacityTarget =>
      mainAmps * (options.dwellingAllowance ? .83 : 1);
  DwellingWire get hot => _wireFor(hotAmpacityTarget);
  bool get reducedNeutral => options.neutralCurrent.trim().isNotEmpty;
  double get neutralAmps =>
      _optionalCurrent(options.neutralCurrent) ?? mainAmps.toDouble();
  DwellingWire get neutralMinimum {
    if (options.path == DwellingWirePath.feeder) {
      final index = mainAmps <= 100
          ? (options.material == DwellingWireMaterial.copper ? 0 : 1)
          : mainAmps <= 200
              ? (options.material == DwellingWireMaterial.copper ? 1 : 2)
              : mainAmps <= 300
                  ? (options.material == DwellingWireMaterial.copper ? 2 : 4)
                  : (options.material == DwellingWireMaterial.copper ? 3 : 5);
      return dwellingWireTable[index];
    }
    final row = _bondingRow;
    final sizes = options.material == DwellingWireMaterial.copper
        ? ['8 AWG', '6 AWG', '4 AWG', '2 AWG', '1/0 AWG', '2/0 AWG']
        : ['6 AWG', '4 AWG', '2 AWG', '1/0 AWG', '3/0 AWG', '4/0 AWG'];
    return dwellingWireTable.firstWhere((w) => w.size == sizes[row]);
  }

  DwellingWire get neutralWire {
    final loadWire = _wireFor(neutralAmps);
    return loadWire.cmil >= neutralMinimum.cmil ? loadWire : neutralMinimum;
  }

  int get _bondingRow {
    final limits = options.material == DwellingWireMaterial.copper
        ? [66360.0, 105600.0, 167800.0, 350000.0, 600000.0, 1100000.0]
        : [105600.0, 167800.0, 250000.0, 500000.0, 900000.0, 1750000.0];
    return limits.indexWhere((limit) => hot.cmil <= limit);
  }

  DwellingWire get tableGecCopper => dwellingWireTable.firstWhere((w) =>
      w.size ==
      ['8 AWG', '6 AWG', '4 AWG', '2 AWG', '1/0 AWG', '2/0 AWG'][_bondingRow]);
  DwellingWire get gecCopper {
    final cap = options.electrode == DwellingElectrode.rodsOnly
        ? 26240
        : options.electrode == DwellingElectrode.concreteOnly
            ? 41740
            : double.infinity;
    return tableGecCopper.cmil <= cap
        ? tableGecCopper
        : dwellingWireTable.firstWhere((w) => w.cmil == cap);
  }

  DwellingWire get feederEgcCopper => dwellingWireTable.firstWhere((w) =>
      w.size ==
      (mainAmps <= 100
          ? '8 AWG'
          : mainAmps <= 200
              ? '6 AWG'
              : mainAmps <= 300
                  ? '4 AWG'
                  : '3 AWG'));
}

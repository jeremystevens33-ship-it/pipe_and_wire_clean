import 'dart:math' as math;

enum ConduitType { emt, imc, rigid, pvc }

class Bender {
  const Bender({
    required this.brand,
    this.model,
    this.displayName,
    required this.conduitSize,
    required this.conduitType,
    required this.clr,
    required this.deduct,
    required this.gain,
  });

  final String brand;
  final String? model;
  final String? displayName;
  final String conduitSize;
  final ConduitType conduitType;
  final double clr;
  final double deduct;
  final double gain;

  /// Human-readable identity, separate from the stable brand/model picker keys.
  String get displayLabel {
    final name = displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    final number = model?.trim();
    if (number == null || number.isEmpty) return brand;
    String compact(String value) => value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final modelKey = compact(number);
    if (modelKey.isEmpty || compact(brand).contains(modelKey)) return brand;
    return '$brand $number';
  }

  // Serialization for storing custom benders
  Map<String, dynamic> toJson() => {
        'brand': brand,
        'model': model,
        'displayName': displayName,
        'conduitSize': conduitSize,
        'conduitType': conduitType.toString().split('.').last,
        'clr': clr,
        'deduct': deduct,
        'gain': gain,
      };

  // Deserialization for loading custom benders
  factory Bender.fromJson(Map<String, dynamic> json) => Bender(
        brand: json['brand'],
        model: json['model'] ?? json['brand'],
        displayName: json['displayName'],
        conduitSize: json['conduitSize'],
        conduitType: ConduitType.values.firstWhere(
            (e) => e.toString().split('.').last == json['conduitType'],
            orElse: () => ConduitType.emt),
        clr: (json['clr'] as num).toDouble(),
        deduct: (json['deduct'] as num).toDouble(),
        gain: (json['gain'] as num).toDouble(),
      );
}

const Map<String, String> pipeSizes = {
  '0.5': '1/2"', '0.75': '3/4"', '1.0': '1"', '1.25': '1 1/4"', '1.5': '1 1/2"',
  '2.0': '2"', '2.5': '2 1/2"', '3.0': '3"', '3.5': '3 1/2"', '4.0': '4"',
};
// Used for the smart GRC default logic
const List<String> pipeSizeOrder = [
  '0.5',
  '0.75',
  '1.0',
  '1.25',
  '1.5',
  '2.0',
  '2.5',
  '3.0',
  '3.5',
  '4.0'
];

// The pickers key on brand, so give this shoe its own selection key.
const _klein51606Brand = 'Klein (Angle Setter) 51606';
const greenlee555ClassicBrand = 'Greenlee 555C Classic';
const greenlee555CxDxSingleBrand = 'Greenlee 555CX/DX Single Shoe';
const greenlee555CxDxComboBrand = 'Greenlee 555CX/DX Combo Shoes';
const greenlee881CtOneShotBrand = 'Greenlee 881CT One-Shot';
const greenlee881TwoShotBrand = 'Greenlee 881 Two-Shot';

/// Exact hydraulic attachment identity. Two-shot records are reference-only:
/// the current calculators do not generate the two-shot bending sequence.
class HydraulicShoeSetup {
  const HydraulicShoeSetup({required this.brand, required this.size,
    required this.group, required this.clr, required this.emtMinimumStub,
    required this.rigidMinimumStub, required this.emtMinimumMark,
    required this.rigidMinimumMark, this.secondShotSpacing});
  final String brand, size, group;
  final double clr, emtMinimumStub, rigidMinimumStub;
  final double emtMinimumMark, rigidMinimumMark;
  final double? secondShotSpacing;
  bool get calculationsSupported => secondShotSpacing == null;
  double minimumStub(ConduitType type) =>
      type == ConduitType.emt ? emtMinimumStub : rigidMinimumStub;
  double minimumMark(ConduitType type) =>
      type == ConduitType.emt ? emtMinimumMark : rigidMinimumMark;
}

// Greenlee IM981 Rev20 (03/20), p.22 Table 2, p.24 and pp.98–99;
// one-shot identities/radii corroborated by Greenlee catalog p.161 (PDF p.163).
// https://cdn.greenlee.com/resources/media?key=3a828182-5ef7-4324-9981-144707da57e2&languageCode=en&type=document
const hydraulicShoeSetups = [
  HydraulicShoeSetup(brand: greenlee881CtOneShotBrand, size: '2.5', group: '27554',
    clr: 13.5, emtMinimumStub: 24, rigidMinimumStub: 24,
    emtMinimumMark: 2.5, rigidMinimumMark: 2.5),
  HydraulicShoeSetup(brand: greenlee881CtOneShotBrand, size: '3.0', group: '27555',
    clr: 16, emtMinimumStub: 27, rigidMinimumStub: 26.75,
    emtMinimumMark: 3, rigidMinimumMark: 2.5),
  HydraulicShoeSetup(brand: greenlee881CtOneShotBrand, size: '3.5', group: '31281',
    clr: 18.625, emtMinimumStub: 31.25, rigidMinimumStub: 30.75,
    emtMinimumMark: 3.5, rigidMinimumMark: 2.5),
  HydraulicShoeSetup(brand: greenlee881CtOneShotBrand, size: '4.0', group: '31274',
    clr: 20.875, emtMinimumStub: 36.25, rigidMinimumStub: 35,
    emtMinimumMark: 4, rigidMinimumMark: 2.5),
  HydraulicShoeSetup(brand: greenlee881TwoShotBrand, size: '3.5', group: '27556',
    clr: 18.625, emtMinimumStub: 31.25, rigidMinimumStub: 30.75,
    emtMinimumMark: 3.5, rigidMinimumMark: 2.5, secondShotSpacing: 14.5),
  HydraulicShoeSetup(brand: greenlee881TwoShotBrand, size: '4.0', group: '27557',
    clr: 21, emtMinimumStub: 36.25, rigidMinimumStub: 35,
    emtMinimumMark: 4, rigidMinimumMark: 2.5, secondShotSpacing: 15.5),
];

HydraulicShoeSetup? hydraulicShoeSetup(String brand, String size) =>
    hydraulicShoeSetups.where((shoe) => shoe.brand == brand && shoe.size == size).firstOrNull;

final List<Bender> benderDatabase = [
  // ===========================================================================
  // HAND BENDERS
  // ===========================================================================

  // Gardner Bender (Hand)
  const Bender(brand: 'Gardner Bender', model: '960 Big Ben', conduitSize: '0.5', conduitType: ConduitType.emt, clr: 3.69, deduct: 5.0, gain: 2.29),
  const Bender(brand: 'Gardner Bender', model: '961 Big Ben', conduitSize: '0.75', conduitType: ConduitType.emt, clr: 4.74, deduct: 6.0, gain: 2.96),
  const Bender(brand: 'Gardner Bender', model: '961 Big Ben', conduitSize: '0.5', conduitType: ConduitType.rigid, clr: 4.74, deduct: 6.0, gain: 2.87),
  const Bender(brand: 'Gardner Bender', model: '962 Big Ben', conduitSize: '1.0', conduitType: ConduitType.emt, clr: 5.81, deduct: 8.0, gain: 3.66),
  const Bender(brand: 'Gardner Bender', model: '962 Big Ben', conduitSize: '0.75', conduitType: ConduitType.rigid, clr: 5.81, deduct: 8.0, gain: 3.54),

  // Greenlee (Hand)
  const Bender(brand: 'Greenlee', model: '840', conduitSize: '0.5', conduitType: ConduitType.emt, clr: 4.1875, deduct: 5.0, gain: 2.503),
  const Bender(brand: 'Greenlee', model: '841', conduitSize: '0.75', conduitType: ConduitType.emt, clr: 5.125, deduct: 6.0, gain: 3.122),
  const Bender(brand: 'Greenlee', model: '841', conduitSize: '0.5', conduitType: ConduitType.rigid, clr: 5.125, deduct: 6.0, gain: 3.040),
  const Bender(brand: 'Greenlee', model: '842', conduitSize: '1.0', conduitType: ConduitType.emt, clr: 6.5, deduct: 8.0, gain: 3.953),
  const Bender(brand: 'Greenlee', model: '842', conduitSize: '0.75', conduitType: ConduitType.rigid, clr: 6.5, deduct: 8.0, gain: 3.840),
  const Bender(brand: 'Greenlee', model: '843', conduitSize: '1.25', conduitType: ConduitType.emt, clr: 9.625, deduct: 11.0, gain: 5.641),
  const Bender(brand: 'Greenlee', model: '843', conduitSize: '1.0', conduitType: ConduitType.rigid, clr: 9.625, deduct: 11.0, gain: 5.446),

  // Greenlee Site-Rite iron F-series. The operator's manual lists the same
  // nominal radius and deduct as the corresponding aluminum A-series.
  const Bender(brand: 'Greenlee (Iron)', model: '840F', conduitSize: '0.5', conduitType: ConduitType.emt, clr: 4.1875, deduct: 5.0, gain: 2.503),
  const Bender(brand: 'Greenlee (Iron)', model: '841F', conduitSize: '0.75', conduitType: ConduitType.emt, clr: 5.125, deduct: 6.0, gain: 3.122),
  const Bender(brand: 'Greenlee (Iron)', model: '841F', conduitSize: '0.5', conduitType: ConduitType.rigid, clr: 5.125, deduct: 6.0, gain: 3.040),
  const Bender(brand: 'Greenlee (Iron)', model: '842F', conduitSize: '1.0', conduitType: ConduitType.emt, clr: 6.5, deduct: 8.0, gain: 3.953),
  const Bender(brand: 'Greenlee (Iron)', model: '842F', conduitSize: '0.75', conduitType: ConduitType.rigid, clr: 6.5, deduct: 8.0, gain: 3.840),
  const Bender(brand: 'Greenlee (Iron)', model: '843F', conduitSize: '1.25', conduitType: ConduitType.emt, clr: 9.625, deduct: 11.0, gain: 5.641),
  const Bender(brand: 'Greenlee (Iron)', model: '843F', conduitSize: '1.0', conduitType: ConduitType.rigid, clr: 9.625, deduct: 11.0, gain: 5.446),

  // Ideal (Hand)
  const Bender(brand: 'Ideal', model: '74-031', conduitSize: '0.5', conduitType: ConduitType.emt, clr: 4.34375, deduct: 5.0, gain: 2.570),
  const Bender(brand: 'Ideal', model: '74-032', conduitSize: '0.75', conduitType: ConduitType.emt, clr: 5.203125, deduct: 6.0, gain: 3.155),
  const Bender(brand: 'Ideal', model: '74-032', conduitSize: '0.5', conduitType: ConduitType.rigid, clr: 5.203125, deduct: 6.0, gain: 3.073),
  const Bender(brand: 'Ideal', model: '74-033', conduitSize: '1.0', conduitType: ConduitType.emt, clr: 7.0, deduct: 8.0, gain: 4.167),
  const Bender(brand: 'Ideal', model: '74-033', conduitSize: '0.75', conduitType: ConduitType.rigid, clr: 7.0, deduct: 8.0, gain: 4.054),
  const Bender(brand: 'Ideal', model: '74-066', conduitSize: '1.25', conduitType: ConduitType.emt, clr: 9.75, deduct: 11.0, gain: 5.694),
  const Bender(brand: 'Ideal', model: '74-066', conduitSize: '1.0', conduitType: ConduitType.rigid, clr: 9.75, deduct: 11.0, gain: 5.499),

  // IDEAL ductile iron heads. Gain is derived from the listed CLR and pipe OD.
  const Bender(brand: 'Ideal (Iron)', model: '74-001', conduitSize: '0.5', conduitType: ConduitType.emt, clr: 4 + 11 / 32, deduct: 5.0, gain: (4 + 11 / 32) * (2 - math.pi / 2) + .706),
  const Bender(brand: 'Ideal (Iron)', model: '74-002', conduitSize: '0.75', conduitType: ConduitType.emt, clr: 5 + 13 / 64, deduct: 6.0, gain: (5 + 13 / 64) * (2 - math.pi / 2) + .922),
  const Bender(brand: 'Ideal (Iron)', model: '74-002', conduitSize: '0.5', conduitType: ConduitType.rigid, clr: 5 + 13 / 64, deduct: 6.0, gain: (5 + 13 / 64) * (2 - math.pi / 2) + .840),
  const Bender(brand: 'Ideal (Iron)', model: '74-003', conduitSize: '1.0', conduitType: ConduitType.emt, clr: 6 + 37 / 64, deduct: 8.0, gain: (6 + 37 / 64) * (2 - math.pi / 2) + 1.163),
  const Bender(brand: 'Ideal (Iron)', model: '74-003', conduitSize: '0.75', conduitType: ConduitType.rigid, clr: 6 + 37 / 64, deduct: 8.0, gain: (6 + 37 / 64) * (2 - math.pi / 2) + 1.050),
  const Bender(brand: 'Ideal (Iron)', model: '74-006', conduitSize: '1.25', conduitType: ConduitType.emt, clr: 9.75, deduct: 11.0, gain: 9.75 * (2 - math.pi / 2) + 1.510),
  const Bender(brand: 'Ideal (Iron)', model: '74-006', conduitSize: '1.0', conduitType: ConduitType.rigid, clr: 9.75, deduct: 11.0, gain: 9.75 * (2 - math.pi / 2) + 1.315),

  // Klein (Hand)
  const Bender(brand: 'Klein (Iron)', model: '56208', conduitSize: '0.5', conduitType: ConduitType.emt, clr: 4.3125, deduct: 5.0, gain: 2.557),
  const Bender(brand: 'Klein (Iron)', model: '56209', conduitSize: '0.75', conduitType: ConduitType.emt, clr: 5.125, deduct: 6.0, gain: 3.122),
  const Bender(brand: 'Klein (Iron)', model: '56209', conduitSize: '0.5', conduitType: ConduitType.rigid, clr: 5.125, deduct: 6.0, gain: 3.040),
  const Bender(brand: 'Klein (Iron)', model: '56210', conduitSize: '1.0', conduitType: ConduitType.emt, clr: 6.5, deduct: 8.0, gain: 3.953),
  const Bender(brand: 'Klein (Iron)', model: '56210', conduitSize: '0.75', conduitType: ConduitType.rigid, clr: 6.5, deduct: 8.0, gain: 3.840),
  const Bender(brand: 'Klein (Iron)', model: '56211', conduitSize: '1.25', conduitType: ConduitType.emt, clr: 9.625, deduct: 11.0, gain: 5.641),
  const Bender(brand: 'Klein (Iron)', model: '56211', conduitSize: '1.0', conduitType: ConduitType.rigid, clr: 9.625, deduct: 11.0, gain: 5.446),
  const Bender(brand: 'Klein (Aluminum)', model: '56206', conduitSize: '0.5', conduitType: ConduitType.emt, clr: 5.0, deduct: 5.0, gain: 2.854),
  const Bender(brand: 'Klein (Aluminum)', model: '56207', conduitSize: '0.75', conduitType: ConduitType.emt, clr: 6.0, deduct: 6.0, gain: 3.497),
  const Bender(brand: 'Klein (Aluminum)', model: '56207', conduitSize: '0.5', conduitType: ConduitType.rigid, clr: 6.0, deduct: 6.0, gain: 3.415),
  // Klein publishes a 4-5/8 in. centerline radius for the 51606.
  const Bender(
    brand: _klein51606Brand,
    model: '51606',
    conduitSize: '0.5',
    conduitType: ConduitType.emt,
    clr: 4.625,
    deduct: 5,
    gain: 4.625 * (2 - math.pi / 2) + .706,
  ),

  // Milwaukee (Hand)
  const Bender(brand: 'Milwaukee', model: '48-22-4080', conduitSize: '0.5', conduitType: ConduitType.emt, clr: 4.5, deduct: 5.0, gain: 2.637),
  const Bender(brand: 'Milwaukee', model: '48-22-4081', conduitSize: '0.75', conduitType: ConduitType.emt, clr: 5.25, deduct: 6.0, gain: 3.175),
  const Bender(brand: 'Milwaukee', model: '48-22-4081', conduitSize: '0.5', conduitType: ConduitType.rigid, clr: 5.25, deduct: 6.0, gain: 3.093),
  const Bender(brand: 'Milwaukee', model: '48-22-4082', conduitSize: '1.0', conduitType: ConduitType.emt, clr: 6.5, deduct: 8.0, gain: 3.953),
  const Bender(brand: 'Milwaukee', model: '48-22-4082', conduitSize: '0.75', conduitType: ConduitType.rigid, clr: 6.5, deduct: 8.0, gain: 3.840),

  // ===========================================================================
  // MECHANICAL BENDERS
  // ===========================================================================

  // Greenlee 1818
  const Bender(brand: 'Greenlee 1818', model: '', conduitSize: '0.5', conduitType: ConduitType.rigid, deduct: 6.0, clr: 2.65625, gain: 1.980),
  const Bender(brand: 'Greenlee 1818', model: '', conduitSize: '0.75', conduitType: ConduitType.rigid, deduct: 8.125, clr: 4.50000, gain: 2.981),
  const Bender(brand: 'Greenlee 1818', model: '', conduitSize: '1.0', conduitType: ConduitType.rigid, deduct: 10.25, clr: 5.87500, gain: 3.837),
  const Bender(brand: 'Greenlee 1818', model: '', conduitSize: '1.25', conduitType: ConduitType.rigid, deduct: 12.375, clr: 7.12500, gain: 4.729),
  const Bender(brand: 'Greenlee 1818', model: '', conduitSize: '1.5', conduitType: ConduitType.rigid, deduct: 15.0, clr: 9.00000, gain: 5.762),
  const Bender(brand: 'Greenlee 1818', model: '', conduitSize: '2.0', conduitType: ConduitType.rigid, deduct: 16.3125, clr: 10.50000, gain: 6.882),
  const Bender(brand: 'Greenlee 1818', model: '', conduitSize: '0.75', conduitType: ConduitType.emt, deduct: 8.6875, clr: 5.09375, gain: 3.106),
  const Bender(brand: 'Greenlee 1818', model: '', conduitSize: '1.0', conduitType: ConduitType.emt, deduct: 10.25, clr: 6.40625, gain: 3.910),
  const Bender(brand: 'Greenlee 1818', model: '', conduitSize: '1.25', conduitType: ConduitType.emt, deduct: 12.625, clr: 7.625, gain: 4.786),
  const Bender(brand: 'Greenlee 1818', model: '', conduitSize: '1.5', conduitType: ConduitType.emt, deduct: 12.9375, clr: 8.28125, gain: 5.290),
  const Bender(brand: 'Greenlee 1818', model: '', conduitSize: '2.0', conduitType: ConduitType.emt, deduct: 15.0, clr: 9.1875, gain: 6.145),

  // Gardner Bender Sidewinder
  const Bender(brand: 'Gardner Bender Sidewinder', model: '', conduitSize: '0.5', conduitType: ConduitType.emt, clr: 4.25, deduct: 6.5, gain: 2.53),
  const Bender(brand: 'Gardner Bender Sidewinder', model: '', conduitSize: '0.75', conduitType: ConduitType.emt, clr: 5.375, deduct: 7.875, gain: 3.228),
  const Bender(brand: 'Gardner Bender Sidewinder', model: '', conduitSize: '1.0', conduitType: ConduitType.emt, clr: 6.75, deduct: 10.75, gain: 4.059),
  const Bender(brand: 'Gardner Bender Sidewinder', model: '', conduitSize: '1.25', conduitType: ConduitType.emt, clr: 8.75, deduct: 13.0, gain: 5.266),
  const Bender(brand: 'Gardner Bender Sidewinder', model: '', conduitSize: '1.5', conduitType: ConduitType.emt, clr: 8.28125, deduct: 13.0, gain: 5.29),
  const Bender(brand: 'Gardner Bender Sidewinder', model: '', conduitSize: '2.0', conduitType: ConduitType.emt, clr: 9.1875, deduct: 15.0, gain: 6.145),
  const Bender(brand: 'Gardner Bender Sidewinder', model: '', conduitSize: '0.5', conduitType: ConduitType.rigid, clr: 4.375, deduct: 5.0625, gain: 2.718),
  const Bender(brand: 'Gardner Bender Sidewinder', model: '', conduitSize: '0.75', conduitType: ConduitType.rigid, clr: 4.5, deduct: 7.5, gain: 2.981),
  const Bender(brand: 'Gardner Bender Sidewinder', model: '', conduitSize: '1.0', conduitType: ConduitType.rigid, clr: 5.75, deduct: 8.125, gain: 3.783),
  const Bender(brand: 'Gardner Bender Sidewinder', model: '', conduitSize: '1.25', conduitType: ConduitType.rigid, clr: 7.25, deduct: 13.0, gain: 4.768),
  const Bender(brand: 'Gardner Bender Sidewinder', model: '', conduitSize: '1.5', conduitType: ConduitType.rigid, clr: 8.25, deduct: 15.0, gain: 5.441),
  const Bender(brand: 'Gardner Bender Sidewinder', model: '', conduitSize: '2.0', conduitType: ConduitType.rigid, clr: 9.5, deduct: 16.25, gain: 6.452),

  // ===========================================================================
  // ELECTRIC BENDERS
  // ===========================================================================

  // 555C Classic: 99936372 / IM 1448 Rev 14 (04/25), printed p.15,
  // Deduct Table; align the mark with the FRONT edge of the hook.
  // https://cdn.greenlee.com/resources/media?key=c621b4f4-74d7-4f13-9e55-148f75359848&languageCode=en&type=document
  // Take-ups are model-specific. Do not reuse these for CX/DX or SG4 shoes.
  // CLR: Greenlee's 555C BENDING RADII catalog table and 52065584 Rev 3 p.12.
  // https://assets.usesi.com/product-media/catalogs/USESI_912067_catalog.pdf
  // Printed p.156 / PDF p.158, explicitly identifies 555C and EMT group 23803.
  // Gain is calculated from nominal CLR and conduit OD, rounded to .001 inch:
  // (2 - pi/2) * CLR + OD. It is not a manufacturer-measured gain table.
  const Bender(brand: greenlee555ClassicBrand, model: '555C', conduitSize: '0.5', conduitType: ConduitType.emt, deduct: 7.0, clr: 4.3125, gain: 2.557),
  const Bender(brand: greenlee555ClassicBrand, model: '555C', conduitSize: '0.5', conduitType: ConduitType.rigid, deduct: 7.5, clr: 4.25, gain: 2.664),
  const Bender(brand: greenlee555ClassicBrand, model: '555C', conduitSize: '0.75', conduitType: ConduitType.emt, deduct: 8.875, clr: 5.5, gain: 3.283),
  const Bender(brand: greenlee555ClassicBrand, model: '555C', conduitSize: '0.75', conduitType: ConduitType.rigid, deduct: 9.0, clr: 5.4375, gain: 3.384),
  const Bender(brand: greenlee555ClassicBrand, model: '555C', conduitSize: '1.0', conduitType: ConduitType.emt, deduct: 10.75, clr: 7.0, gain: 4.167),
  const Bender(brand: greenlee555ClassicBrand, model: '555C', conduitSize: '1.0', conduitType: ConduitType.rigid, deduct: 11.0, clr: 6.9375, gain: 4.293),
  const Bender(brand: greenlee555ClassicBrand, model: '555C', conduitSize: '1.25', conduitType: ConduitType.emt, deduct: 13.125, clr: 8.8125, gain: 5.292),
  const Bender(brand: greenlee555ClassicBrand, model: '555C', conduitSize: '1.25', conduitType: ConduitType.rigid, deduct: 14.0, clr: 8.75, gain: 5.416),
  const Bender(brand: greenlee555ClassicBrand, model: '555C', conduitSize: '1.5', conduitType: ConduitType.emt, deduct: 13.875, clr: 8.375, gain: 5.335),
  const Bender(brand: greenlee555ClassicBrand, model: '555C', conduitSize: '1.5', conduitType: ConduitType.rigid, deduct: 14.25, clr: 8.25, gain: 5.441),
  const Bender(brand: greenlee555ClassicBrand, model: '555C', conduitSize: '2.0', conduitType: ConduitType.emt, deduct: 15.375, clr: 9.25, gain: 6.167),
  const Bender(brand: greenlee555ClassicBrand, model: '555C', conduitSize: '2.0', conduitType: ConduitType.rigid, deduct: 16.125, clr: 9.0, gain: 6.238),

  // CX/DX Single: 52065584 Rev 3 (01/19), pp.11-12; groups 13934 / 28008.
  // https://cdn.greenlee.com/resources/media?key=ef718feb-3f4e-434a-95f2-a90e3199e8df&languageCode=en&type=document
  // CX/DX Combo: 52055799 Rev 3 (08/13), pp.17-18, COMBO deduct rows
  // and the Combo Shoe Group and Single-Shoe Groups radius table.
  // https://objects.eanixter.com/PD550326.PDF
  // These nominal tables match, but keep separate attachment identities.
  // Excludes legacy 180-degree shoes and SG4. Minimum stub: deduct + 2 inches.
  // Gain uses the same nominal CLR/OD convention as Classic above.
  const Bender(brand: greenlee555CxDxSingleBrand, model: 'CX/DX Single', conduitSize: '0.5', conduitType: ConduitType.emt, deduct: 7.5, clr: 4.3125, gain: 2.557),
  const Bender(brand: greenlee555CxDxSingleBrand, model: 'CX/DX Single', conduitSize: '0.75', conduitType: ConduitType.emt, deduct: 9, clr: 5.5, gain: 3.283),
  const Bender(brand: greenlee555CxDxSingleBrand, model: 'CX/DX Single', conduitSize: '1.0', conduitType: ConduitType.emt, deduct: 11, clr: 7, gain: 4.167),
  const Bender(brand: greenlee555CxDxSingleBrand, model: 'CX/DX Single', conduitSize: '1.25', conduitType: ConduitType.emt, deduct: 13.625, clr: 8.8125, gain: 5.292),
  const Bender(brand: greenlee555CxDxSingleBrand, model: 'CX/DX Single', conduitSize: '1.5', conduitType: ConduitType.emt, deduct: 14.875, clr: 8.375, gain: 5.335),
  const Bender(brand: greenlee555CxDxSingleBrand, model: 'CX/DX Single', conduitSize: '2.0', conduitType: ConduitType.emt, deduct: 16.375, clr: 9.25, gain: 6.167),
  const Bender(brand: greenlee555CxDxSingleBrand, model: 'CX/DX Single', conduitSize: '0.5', conduitType: ConduitType.rigid, deduct: 7.5, clr: 4.25, gain: 2.664),
  const Bender(brand: greenlee555CxDxSingleBrand, model: 'CX/DX Single', conduitSize: '0.75', conduitType: ConduitType.rigid, deduct: 9, clr: 5.4375, gain: 3.384),
  const Bender(brand: greenlee555CxDxSingleBrand, model: 'CX/DX Single', conduitSize: '1.0', conduitType: ConduitType.rigid, deduct: 11, clr: 6.9375, gain: 4.293),
  const Bender(brand: greenlee555CxDxSingleBrand, model: 'CX/DX Single', conduitSize: '1.25', conduitType: ConduitType.rigid, deduct: 13.625, clr: 8.75, gain: 5.416),
  const Bender(brand: greenlee555CxDxSingleBrand, model: 'CX/DX Single', conduitSize: '1.5', conduitType: ConduitType.rigid, deduct: 14.875, clr: 8.25, gain: 5.441),
  const Bender(brand: greenlee555CxDxSingleBrand, model: 'CX/DX Single', conduitSize: '2.0', conduitType: ConduitType.rigid, deduct: 16.125, clr: 9, gain: 6.238),
  const Bender(brand: greenlee555CxDxComboBrand, model: 'CX/DX Combo', conduitSize: '0.5', conduitType: ConduitType.emt, deduct: 7.5, clr: 4.3125, gain: 2.557),
  const Bender(brand: greenlee555CxDxComboBrand, model: 'CX/DX Combo', conduitSize: '0.75', conduitType: ConduitType.emt, deduct: 9, clr: 5.5, gain: 3.283),
  const Bender(brand: greenlee555CxDxComboBrand, model: 'CX/DX Combo', conduitSize: '1.0', conduitType: ConduitType.emt, deduct: 11, clr: 7, gain: 4.167),
  const Bender(brand: greenlee555CxDxComboBrand, model: 'CX/DX Combo', conduitSize: '1.25', conduitType: ConduitType.emt, deduct: 13.625, clr: 8.8125, gain: 5.292),
  const Bender(brand: greenlee555CxDxComboBrand, model: 'CX/DX Combo', conduitSize: '1.5', conduitType: ConduitType.emt, deduct: 14.875, clr: 8.375, gain: 5.335),
  const Bender(brand: greenlee555CxDxComboBrand, model: 'CX/DX Combo', conduitSize: '2.0', conduitType: ConduitType.emt, deduct: 16.375, clr: 9.25, gain: 6.167),
  const Bender(brand: greenlee555CxDxComboBrand, model: 'CX/DX Combo', conduitSize: '0.5', conduitType: ConduitType.rigid, deduct: 7.5, clr: 4.25, gain: 2.664),
  const Bender(brand: greenlee555CxDxComboBrand, model: 'CX/DX Combo', conduitSize: '0.75', conduitType: ConduitType.rigid, deduct: 9, clr: 5.4375, gain: 3.384),
  const Bender(brand: greenlee555CxDxComboBrand, model: 'CX/DX Combo', conduitSize: '1.0', conduitType: ConduitType.rigid, deduct: 11, clr: 6.9375, gain: 4.293),
  const Bender(brand: greenlee555CxDxComboBrand, model: 'CX/DX Combo', conduitSize: '1.25', conduitType: ConduitType.rigid, deduct: 13.625, clr: 8.75, gain: 5.416),
  const Bender(brand: greenlee555CxDxComboBrand, model: 'CX/DX Combo', conduitSize: '1.5', conduitType: ConduitType.rigid, deduct: 14.875, clr: 8.25, gain: 5.441),
  const Bender(brand: greenlee555CxDxComboBrand, model: 'CX/DX Combo', conduitSize: '2.0', conduitType: ConduitType.rigid, deduct: 16.125, clr: 9, gain: 6.238),

  // Gardner Bender Cyclone
  const Bender(brand: 'Gardner Bender Cyclone B2000', model: '', conduitSize: '0.5', conduitType: ConduitType.emt, clr: 4.375, deduct: 7.625, gain: 2.584),
  const Bender(brand: 'Gardner Bender Cyclone B2000', model: '', conduitSize: '0.75', conduitType: ConduitType.emt, clr: 5.375, deduct: 8.5, gain: 3.228),
  const Bender(brand: 'Gardner Bender Cyclone B2000', model: '', conduitSize: '1.0', conduitType: ConduitType.emt, clr: 6.5, deduct: 11.0, gain: 3.953),
  const Bender(brand: 'Gardner Bender Cyclone B2000', model: '', conduitSize: '1.25', conduitType: ConduitType.emt, clr: 7.84375, deduct: 13.0, gain: 4.877),
  const Bender(brand: 'Gardner Bender Cyclone B2000', model: '', conduitSize: '1.5', conduitType: ConduitType.emt, clr: 8.375, deduct: 13.5, gain: 5.336),
  const Bender(brand: 'Gardner Bender Cyclone B2000', model: '', conduitSize: '2.0', conduitType: ConduitType.emt, clr: 9.65625, deduct: 15.5, gain: 6.342),
  const Bender(brand: 'Gardner Bender Cyclone B2000', model: '', conduitSize: '0.5', conduitType: ConduitType.rigid, clr: 4.375, deduct: 7.75, gain: 2.718),
  const Bender(brand: 'Gardner Bender Cyclone B2000', model: '', conduitSize: '0.75', conduitType: ConduitType.rigid, clr: 5.3125, deduct: 9.0, gain: 3.330),
  const Bender(brand: 'Gardner Bender Cyclone B2000', model: '', conduitSize: '1.0', conduitType: ConduitType.rigid, clr: 6.21875, deduct: 11.0, gain: 3.984),
  const Bender(brand: 'Gardner Bender Cyclone B2000', model: '', conduitSize: '1.25', conduitType: ConduitType.rigid, clr: 7.71875, deduct: 12.75, gain: 4.973),
  const Bender(brand: 'Gardner Bender Cyclone B2000', model: '', conduitSize: '1.5', conduitType: ConduitType.rigid, clr: 8.234375, deduct: 13.5, gain: 5.435),
  const Bender(brand: 'Gardner Bender Cyclone B2000', model: '', conduitSize: '2.0', conduitType: ConduitType.rigid, clr: 9.453125, deduct: 15.75, gain: 6.432),

  // ===========================================================================
  // HYDRAULIC BENDERS
  // ===========================================================================

  // 881CT one-shot groups only. Deduct: IM981 Rev20 p.22, saddle outside edge.
  // Nominal CLR: groups 27554/27555/31281/31274, catalog p.161 / manual pp.98–99.
  // Gain = (2 - pi/2) * nominal CLR + OD, rounded .001; not a measured gain.
  // Legacy generic "Greenlee 881" saved numbers are not migrated.
  const Bender(brand: greenlee881CtOneShotBrand, model: '881CT / 27554', conduitSize: '2.5', conduitType: ConduitType.rigid, clr: 13.5, deduct: 21.5, gain: 8.669),
  const Bender(brand: greenlee881CtOneShotBrand, model: '881CT / 27555', conduitSize: '3.0', conduitType: ConduitType.rigid, clr: 16, deduct: 24.25, gain: 10.367),
  const Bender(brand: greenlee881CtOneShotBrand, model: '881CT / 31281', conduitSize: '3.5', conduitType: ConduitType.rigid, clr: 18.625, deduct: 28.25, gain: 11.994),
  const Bender(brand: greenlee881CtOneShotBrand, model: '881CT / 31274', conduitSize: '4.0', conduitType: ConduitType.rigid, clr: 20.875, deduct: 32.5, gain: 13.460),
  const Bender(brand: greenlee881CtOneShotBrand, model: '881CT / 27554', conduitSize: '2.5', conduitType: ConduitType.emt, clr: 13.5, deduct: 21.5, gain: 8.669),
  const Bender(brand: greenlee881CtOneShotBrand, model: '881CT / 27555', conduitSize: '3.0', conduitType: ConduitType.emt, clr: 16, deduct: 24, gain: 10.367),
  const Bender(brand: greenlee881CtOneShotBrand, model: '881CT / 31281', conduitSize: '3.5', conduitType: ConduitType.emt, clr: 18.625, deduct: 27.75, gain: 11.994),
  const Bender(brand: greenlee881CtOneShotBrand, model: '881CT / 31274', conduitSize: '4.0', conduitType: ConduitType.emt, clr: 20.875, deduct: 32.25, gain: 13.460),

  // Gardner Bender Ultra-E
  const Bender(brand: 'Gardner Bender Ultra-E', model: '', conduitSize: '2.5', conduitType: ConduitType.rigid, clr: 13.5, deduct: 15.625, gain: 8.669),
  const Bender(brand: 'Gardner Bender Ultra-E', model: '', conduitSize: '3.0', conduitType: ConduitType.rigid, clr: 15.875, deduct: 18.25, gain: 10.314),
  const Bender(brand: 'Gardner Bender Ultra-E', model: '', conduitSize: '3.5', conduitType: ConduitType.rigid, clr: 18.5, deduct: 21.25, gain: 11.940),
  const Bender(brand: 'Gardner Bender Ultra-E', model: '', conduitSize: '4.0', conduitType: ConduitType.rigid, clr: 21.0, deduct: 24.125, gain: 13.513),
  const Bender(brand: 'Gardner Bender Ultra-E', model: '', conduitSize: '2.5', conduitType: ConduitType.emt, clr: 13.5, deduct: 15.625, gain: 8.669),
  const Bender(brand: 'Gardner Bender Ultra-E', model: '', conduitSize: '3.0', conduitType: ConduitType.emt, clr: 15.875, deduct: 18.25, gain: 10.314),
  const Bender(brand: 'Gardner Bender Ultra-E', model: '', conduitSize: '3.5', conduitType: ConduitType.emt, clr: 18.5, deduct: 21.25, gain: 11.940),
  const Bender(brand: 'Gardner Bender Ultra-E', model: '', conduitSize: '4.0', conduitType: ConduitType.emt, clr: 21.0, deduct: 24.125, gain: 13.513),
];

Iterable<Bender> bendersForConduit(
  Iterable<Bender> benders, {
  required String conduitSize,
  required ConduitType conduitType,
}) =>
    benders.where((bender) =>
        bender.conduitSize == conduitSize &&
        bender.conduitType == conduitType);

Iterable<Bender> matchingBenderModels({
  required String brand,
  required String conduitSize,
  required ConduitType conduitType,
}) =>
    bendersForConduit(
      benderDatabase,
      conduitSize: conduitSize,
      conduitType: conduitType,
    ).where((bender) => bender.brand == brand);

const Set<String> mechanicalBenderBrands = {
  'Greenlee 1818',
  'Gardner Bender Sidewinder',
};

const Set<String> electricBenderBrands = {
  'Greenlee 555',
  greenlee555ClassicBrand,
  greenlee555CxDxSingleBrand,
  greenlee555CxDxComboBrand,
  'Gardner Bender Cyclone B2000',
};

const Set<String> hydraulicBenderBrands = {
  'Greenlee 881',
  greenlee881CtOneShotBrand,
  'Gardner Bender Ultra-E',
};

const Set<String> mechanicalElectricBenderBrands = {
  ...mechanicalBenderBrands,
  ...electricBenderBrands,
  ...hydraulicBenderBrands,
};

// Centralized Bender Selection Logic
// =============================================================================

/// Returns grouped brand lists for dropdowns (Hand, Mechanical, Electric, Hydraulic).
List<Map<String, String>> getGroupedBenderBrands({
  Iterable<Bender>? compatibleBenders,
}) {
  final benders = (compatibleBenders ?? benderDatabase).toList();
  String? selectedModelLabel(String brand) {
    // Only identify a model when the caller has filtered to the selected
    // conduit and that brand resolves to one unambiguous display identity.
    if (compatibleBenders == null) return null;
    final labels = benders.where((b) => b.brand == brand)
        .map((b) => b.displayLabel).toSet();
    return labels.length == 1 ? labels.single : null;
  }
  final handBenders = benders
      .where((b) => !mechanicalElectricBenderBrands.contains(b.brand))
      .map((b) => b.brand).toSet().toList()..sort();

  final mechanical = benders
      .where((b) => mechanicalBenderBrands.contains(b.brand))
      .map((b) => b.brand).toSet().toList()..sort();

  final electric = benders
      .where((b) => electricBenderBrands.contains(b.brand))
      .map((b) => b.brand).toSet().toList()..sort();

  final hydraulic = benders
      .where((b) => hydraulicBenderBrands.contains(b.brand))
      .map((b) => b.brand).toSet().toList()..sort();

  Map<String, String> handBenderRow(String name) {
    final (vendor, material) = switch (name) {
      'Ideal' => ('Ideal', 'ALUM'),
      'Ideal (Iron)' => ('Ideal', 'IRON'),
      'Greenlee' => ('Greenlee', 'ALUM'),
      'Greenlee (Iron)' => ('Greenlee', 'IRON'),
      'Klein (Aluminum)' => ('Klein', 'ALUM'),
      'Klein (Iron)' => ('Klein', 'IRON'),
      _ => (null, null),
    };
    final model = compatibleBenders == null
        ? null
        : benders.where((b) => b.brand == name).singleOrNull?.model;
    return {
      'type': 'bender',
      'name': name,
      if (selectedModelLabel(name) case final label?) 'label': label,
      if (vendor != null && material != null) ...{
        'vendor': vendor,
        // The legacy 74-066 profile has no verified material designation.
        if (model != '74-066') 'material': material,
        if (model != null && model.isNotEmpty) 'model': model,
      },
    };
  }

  return [
    if (handBenders.isNotEmpty) {'type': 'header', 'name': 'HAND BENDERS'},
    ...handBenders.map(handBenderRow),
    if (mechanical.isNotEmpty) {'type': 'header', 'name': 'MECHANICAL BENDERS'},
    ...mechanical.map((name) => {'type': 'bender', 'name': name}),
    if (electric.isNotEmpty) {'type': 'header', 'name': 'ELECTRIC BENDERS'},
    ...electric.map((name) => {'type': 'bender', 'name': name}),
    if (hydraulic.isNotEmpty) {'type': 'header', 'name': 'HYDRAULIC BENDERS'},
    ...hydraulic.map((name) => {'type': 'bender', 'name': name}),
  ];
}

/// Builds the grouped picker for a selected conduit.
List<Map<String, String>> getBenderPickerRows({
  required String conduitSize,
  required ConduitType conduitType,
  Iterable<Bender> customBenders = const [],
}) {
  final builtIn = bendersForConduit(
    benderDatabase,
    conduitSize: conduitSize,
    conduitType: conduitType,
  );
  final customNames = bendersForConduit(
    customBenders,
    conduitSize: conduitSize,
    conduitType: conduitType,
  ).map((bender) => bender.brand).toSet();
  return [
    ...getGroupedBenderBrands(compatibleBenders: builtIn),
    if (conduitType == ConduitType.emt || conduitType == ConduitType.rigid)
      if (hydraulicShoeSetup(greenlee881TwoShotBrand, conduitSize) case final shoe?)
      {'type': 'setup_info', 'name': greenlee881TwoShotBrand,
        'label': '$greenlee881TwoShotBrand • Details',
        'details': 'Older 881 two-shot setup: shoe group ${shoe.group}, '
            'nominal CLR ${shoe.clr}". Minimum stub: ${shoe.minimumStub(conduitType)}"; '
            'first saddle mark at least ${shoe.minimumMark(conduitType)}" from the end. '
            'The second 90° shot mark is ${shoe.secondShotSpacing}" after the first.\n\n'
            'Dedicated two-shot calculations are not available yet. These shoes '
            'and follow bars require their own bending sequence. This entry is '
            'reference only and does not select a one-shot calculation.'},
    if (customNames.isNotEmpty) {'type': 'header', 'name': 'SAVED BENDERS'},
    for (final name in customNames) {'type': 'custom_bender', 'name': name},
    if (builtIn.isEmpty && customNames.isEmpty)
      {'type': 'header', 'name': 'NO MATCHING BENDERS'},
  ];
}

/// Returns a map of pipe sizes filtered by the capacity of the selected brand.
Map<String, String> getFilteredPipeSizes(String? brand) {
  if (brand == null) return pipeSizes;
  if (brand == _klein51606Brand) return {'0.5': pipeSizes['0.5']!};

  final List<String> availableSizes = [];

  // Rules based on brand names
  if (brand.contains('555') ||
      brand.contains('1818') ||
      brand.contains('Cyclone') ||
      brand.contains('Sidewinder')) {
    // Machine/Electric Benders: Capped at 2"
    final int maxIndex = pipeSizeOrder.indexOf('2.0');
    availableSizes.addAll(pipeSizeOrder.sublist(0, maxIndex + 1));
  } else if (brand.contains('881') || brand.contains('Ultra-E')) {
    // Large Hydraulic Benders: 2.5" to 4"
    availableSizes.addAll(['2.5', '3.0', '3.5', '4.0']);
  } else if (brand.contains('Aluminum')) {
    // Specialized Klein Aluminum: Capped at 3/4"
    final int maxIndex = pipeSizeOrder.indexOf('0.75');
    availableSizes.addAll(pipeSizeOrder.sublist(0, maxIndex + 1));
  } else if (brand.contains('Milwaukee')) {
    // Milwaukee Iron Hand Benders: Capped at 1"
    final int maxIndex = pipeSizeOrder.indexOf('1.0');
    availableSizes.addAll(pipeSizeOrder.sublist(0, maxIndex + 1));
  } else {
    // Standard Hand Benders (Ideal, Greenlee, Klein Iron, Big Ben): Capped at 1-1/4"
    final int maxIndex = pipeSizeOrder.indexOf('1.25');
    availableSizes.addAll(pipeSizeOrder.sublist(0, maxIndex + 1));
  }

  return Map.fromEntries(
    pipeSizes.entries.where((entry) => availableSizes.contains(entry.key)),
  );
}

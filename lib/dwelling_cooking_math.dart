import 'dart:math' as math;
import 'dwelling_load_math.dart';

enum CookingEquipmentKind { range, wallOven, cooktop }

extension CookingEquipmentLabel on CookingEquipmentKind {
  String get label => switch (this) {
        CookingEquipmentKind.range => 'Electric range',
        CookingEquipmentKind.wallOven => 'Wall oven',
        CookingEquipmentKind.cooktop => 'Cooktop',
      };
  double get practiceVa => switch (this) {
        CookingEquipmentKind.range => 12000,
        CookingEquipmentKind.wallOven => 4500,
        CookingEquipmentKind.cooktop => 8000,
      };
}

class DwellingCookingAppliance {
  const DwellingCookingAppliance({required this.kind, required this.load});
  final CookingEquipmentKind kind;
  final DwellingAppliance load;
  Map<String, dynamic> toJson() => {'kind': kind.name, 'load': load.toJson()};
  factory DwellingCookingAppliance.fromJson(Map<String, dynamic> data) =>
      DwellingCookingAppliance(
          kind: CookingEquipmentKind.values.byName(data['kind'] as String),
          load: DwellingAppliance.fromJson(
              Map<String, dynamic>.from(data['load'] as Map)));
}

/// 2023 220.55 single-phase household feeder/service demand, not branch sizing.
/// Column C is the default; Note 3 is considered when ALL table appliances fit
/// A/B. Notes 1/2 only applied to qualifying range-only groups. Other large or
/// mixed combinations retain 100% nameplate instead of guessing a reduction.
class DwellingCookingLoad2023 {
  DwellingCookingLoad2023(Iterable<DwellingCookingAppliance> entries)
      : entries = List.unmodifiable(entries) {
    if (!connectedVa.isFinite || count < 0) {
      throw ArgumentError('Cooking total is too large.');
    }
  }
  final List<DwellingCookingAppliance> entries;
  int get count => entries.fold(0, (sum, e) => sum + e.load.quantity);
  double get connectedVa =>
      entries.fold(0.0, (sum, e) => sum + e.load.connectedVa);
  Iterable<DwellingCookingAppliance> get _table =>
      entries.where((e) => e.load.unitVa > 1750);
  double get _smallVa => entries
      .where((e) => e.load.unitVa <= 1750)
      .fold(0.0, (sum, e) => sum + e.load.connectedVa);
  static double columnCKw(int count) {
    if (count < 1) {
      throw ArgumentError('At least one cooking appliance is required.');
    }
    if (count <= 5) return const [8.0, 11.0, 14.0, 17.0, 20.0][count - 1];
    if (count <= 30) return count + 15.0;
    return 25 + .75 * count;
  }

  static double _aFactor(int n) => n > 25
      ? .30
      : const [
          .80,
          .75,
          .70,
          .66,
          .62,
          .59,
          .56,
          .53,
          .51,
          .49,
          .47,
          .45,
          .43,
          .41,
          .40,
          .39,
          .38,
          .37,
          .36,
          .35,
          .34,
          .33,
          .32,
          .31,
          .30
        ][n - 1];
  static double _bFactor(int n) {
    if (n > 60) return .16;
    if (n > 50) return .18;
    if (n > 40) return .20;
    if (n > 30) return .22;
    if (n > 25) return .24;
    return const [
      .80,
      .65,
      .55,
      .50,
      .45,
      .43,
      .40,
      .36,
      .35,
      .34,
      .32,
      .32,
      .32,
      .32,
      .32,
      .28,
      .28,
      .28,
      .28,
      .28,
      .26,
      .26,
      .26,
      .26,
      .26
    ][n - 1];
  }

  bool get usesFullNameplateFallback =>
      _table.any((e) => e.load.unitVa > 27000) ||
      (_table.any((e) => e.load.unitVa > 12000) && !_rangeNotesApply);
  bool get _rangeNotesApply =>
      _table.isNotEmpty &&
      _table.every((e) =>
          e.kind == CookingEquipmentKind.range &&
          e.load.unitVa > 8750 &&
          e.load.unitVa <= 27000);
  int get tableCount => _table.fold(0, (sum, e) => sum + e.load.quantity);
  double get columnCVa => tableCount == 0 ? 0 : columnCKw(tableCount) * 1000;
  int get extraRangeKw {
    if (!_rangeNotesApply || !_table.any((e) => e.load.unitVa > 12000)) {
      return 0;
    }
    final averageKw = _table.fold(
            0.0,
            (sum, e) =>
                sum + math.max(12, e.load.unitVa / 1000) * e.load.quantity) /
        tableCount;
    return (averageKw - 12).round(); // whole kW or major fraction (>=0.5)
  }

  double? get note3Va {
    if (_table.isEmpty || _table.any((e) => e.load.unitVa > 8750)) return null;
    double demand = 0;
    for (final a in [true, false]) {
      final group =
          _table.where((e) => a ? e.load.unitVa < 3500 : e.load.unitVa >= 3500);
      final n = group.fold(0, (sum, e) => sum + e.load.quantity);
      if (n > 0) {
        demand += group.fold(0.0, (sum, e) => sum + e.load.connectedVa) *
            (a ? _aFactor(n) : _bFactor(n));
      }
    }
    return demand;
  }

  double get demandVa {
    if (_table.isEmpty || usesFullNameplateFallback) return connectedVa;
    final c = columnCVa * (1 + extraRangeKw * .05);
    return _smallVa + math.min(c, note3Va ?? c);
  }

  String get method {
    if (entries.isEmpty) return 'No cooking equipment entered';
    if (_table.isEmpty) return '100% nameplate — no appliance exceeds 1.75 kW';
    if (usesFullNameplateFallback) {
      return '100% nameplate — this combination needs table-note review before reducing its load';
    }
    if (note3Va != null && note3Va! < columnCVa) {
      return 'Table 220.55 Note 3 • Columns A/B, grouped by rating';
    }
    if (extraRangeKw > 0) {
      return 'Column C + range Notes 1/2 • $extraRangeKw kW over 12 • ${extraRangeKw * 5}% increase';
    }
    return 'Table 220.55 • Column C';
  }
}

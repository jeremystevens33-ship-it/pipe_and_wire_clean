import 'dart:math' as math;
import 'dwelling_hvac_math.dart';

enum NeutralConnection {
  unknown,
  line1,
  line2,
  lineToLine,
  distributed,
  cookingDryer,
  planned,
  mixedConservative
}

extension NeutralConnectionLabel on NeutralConnection {
  String get label => switch (this) {
        NeutralConnection.unknown => 'Choose connection',
        NeutralConnection.line1 => '120 V • line 1',
        NeutralConnection.line2 => '120 V • line 2',
        NeutralConnection.lineToLine => '240 V only • no neutral load',
        NeutralConnection.distributed => '120 V circuits distributed equally',
        NeutralConnection.cookingDryer => '120/240 V • cooking / dryer neutral',
        NeutralConnection.planned => 'From planned L1 / L2 allocation',
        NeutralConnection.mixedConservative =>
          '120/240 V • full neutral allowance',
      };
}

/// VA is category demand, not another connected-load addition. Cooking/dryer
/// neutral VA is calculated from the applicable demand tables before this stage.
class DwellingNeutralLoad {
  const DwellingNeutralLoad(
      {required this.key,
      required this.label,
      required this.va,
      this.use = HvacUse.both,
      this.allowDistributed = false,
      this.plannedLine1Fraction,
      this.sharedNeutralVa});
  final String key, label;
  final double va;
  final HvacUse use;
  final bool allowDistributed;
  final double? sharedNeutralVa;
  final double? plannedLine1Fraction;
  List<NeutralConnection> get connections => [
        NeutralConnection.unknown,
        NeutralConnection.line1,
        NeutralConnection.line2,
        if (!allowDistributed) NeutralConnection.lineToLine,
        if (allowDistributed) NeutralConnection.distributed,
        if (sharedNeutralVa != null) NeutralConnection.cookingDryer,
        if (plannedLine1Fraction != null) NeutralConnection.planned,
        if (!allowDistributed) NeutralConnection.mixedConservative,
      ];
}

class DwellingNeutralMotor {
  const DwellingNeutralMotor(
      {required this.sourceKey,
      required this.va,
      required this.volts,
      required this.use});
  final String sourceKey;
  final double va, volts;
  final HvacUse use;
}

/// 2023 220.61(A)/(B)(1), 120/240 V single phase only. Uses the larger
/// calculated line-to-neutral demand, not the difference of simultaneous amps.
/// No optional over-200 A reduction is taken. Unknown connections include the
/// full input on EACH line as a conservative preview and prevent confirmation.
class DwellingNeutral2023 {
  DwellingNeutral2023(
      {required Iterable<DwellingNeutralLoad> loads,
      required Map<String, NeutralConnection> connections,
      Iterable<DwellingNeutralMotor> motors = const [],
      this.noncoincident = false,
      this.heatingExtraVa = 0,
      this.coolingExtraVa = 0,
      this.heatingNeutralFloorVa = 0,
      this.coolingNeutralFloorVa = 0,
      this.combinedExtraVa = 0})
      : loads = List.unmodifiable(loads),
        connections = Map.unmodifiable(connections),
        motors = List.unmodifiable(motors) {
    final keys = <String>{};
    for (final load in this.loads) {
      if (!keys.add(load.key) ||
          !load.va.isFinite ||
          load.va < 0 ||
          (load.plannedLine1Fraction != null &&
              (!load.plannedLine1Fraction!.isFinite ||
                  load.plannedLine1Fraction! < 0 ||
                  load.plannedLine1Fraction! > 1)) ||
          (load.sharedNeutralVa != null &&
              (!load.sharedNeutralVa!.isFinite ||
                  load.sharedNeutralVa! < 0 ||
                  load.sharedNeutralVa! > load.va))) {
        throw ArgumentError('Invalid neutral load.');
      }
      if (!load.connections.contains(connection(load))) {
        throw ArgumentError('Invalid load connection.');
      }
    }
    for (final m in this.motors) {
      if (!keys.contains(m.sourceKey) ||
          !m.va.isFinite ||
          m.va <= 0 ||
          !m.volts.isFinite ||
          m.volts <= 0) {
        throw ArgumentError('Invalid linked neutral motor.');
      }
    }
    if ([
          heatingExtraVa,
          coolingExtraVa,
          combinedExtraVa,
          heatingNeutralFloorVa,
          coolingNeutralFloorVa
        ].any((v) => !v.isFinite || v < 0) ||
        !highestLineAmps.isFinite ||
        !amps.isFinite) {
      throw ArgumentError('Invalid neutral total.');
    }
  }
  final List<DwellingNeutralLoad> loads;
  final Map<String, NeutralConnection> connections;
  final List<DwellingNeutralMotor> motors;
  final bool noncoincident;
  final double heatingExtraVa, coolingExtraVa, combinedExtraVa;
  final double heatingNeutralFloorVa, coolingNeutralFloorVa;
  NeutralConnection connection(DwellingNeutralLoad load) =>
      connections[load.key] ?? NeutralConnection.unknown;
  int get pending =>
      loads.where((l) => connection(l) == NeutralConnection.unknown).length;
  bool _active(HvacUse use, HvacUse? mode) =>
      mode == null || use == HvacUse.both || use == mode;
  double _portion(NeutralConnection c, int line, {required bool neutral}) =>
      switch (c) {
        NeutralConnection.line1 => line == 1 ? 1 : 0,
        NeutralConnection.line2 => line == 2 ? 1 : 0,
        NeutralConnection.lineToLine => neutral ? 0 : .5,
        NeutralConnection.distributed || NeutralConnection.cookingDryer => .5,
        NeutralConnection.unknown => 1,
        NeutralConnection.planned =>
          throw StateError('Planned connection needs the source allocation.'),
        NeutralConnection.mixedConservative => neutral ? 1 : .5,
      };
  double _motorPortion(DwellingNeutralMotor m, int line, bool neutral) {
    final source = loads.firstWhere((l) => l.key == m.sourceKey);
    final c = connection(source);
    if (c == NeutralConnection.cookingDryer ||
        c == NeutralConnection.mixedConservative) {
      if (m.volts == 240 || m.volts == 230) return neutral ? 0 : .5;
      // No side assignment is available for a 120 V motor inside mixed-voltage
      // equipment. Carry it on both lines rather than assume a balanced half.
      return 1;
    }
    if (c == NeutralConnection.planned) {
      final share = line == 1
          ? source.plannedLine1Fraction!
          : 1 - source.plannedLine1Fraction!;
      return share > 0 ? 1 : 0;
    }
    return _loadPortion(source, line, neutral: neutral);
  }

  double _loadPortion(DwellingNeutralLoad load, int line,
      {required bool neutral}) {
    final c = connection(load);
    if (c == NeutralConnection.planned) {
      return line == 1
          ? load.plannedLine1Fraction!
          : 1 - load.plannedLine1Fraction!;
    }
    return _portion(c, line, neutral: neutral);
  }

  double _case(int line, HvacUse? mode, bool neutral) {
    var total = 0.0;
    for (final load in loads.where((l) => _active(l.use, mode))) {
      final c = connection(load);
      final va = neutral && c == NeutralConnection.cookingDryer
          ? load.sharedNeutralVa!
          : load.va;
      total += va * _loadPortion(load, line, neutral: neutral);
    }
    // Per-line maximum is deliberately conservative where a 120 V motor is not
    // the same motor that governs the full two-line service allowance.
    var motorExtra = 0.0;
    var largestBase = 0.0;
    for (final m in motors.where((m) => _active(m.use, mode))) {
      motorExtra =
          math.max(motorExtra, m.va * .25 * _motorPortion(m, line, neutral));
      largestBase = math.max(largestBase, m.va * .25);
    }
    total += motorExtra;
    if (neutral) {
      final floor = mode == HvacUse.heating
          ? heatingNeutralFloorVa
          : mode == HvacUse.cooling
              ? coolingNeutralFloorVa
              : 0.0;
      // If the smaller A/C case has neutral-connected equipment, retain its
      // complete-unit comparison allowance on either line, conservatively.
      total += math.max(0, floor - motorExtra);
    }
    if (!neutral) {
      final floor = mode == HvacUse.heating
          ? heatingExtraVa
          : mode == HvacUse.cooling
              ? coolingExtraVa
              : combinedExtraVa;
      // Preserve any complete-unit A/C comparison floor from the load engine.
      // Add its remaining VA on each line; never silently discard that floor.
      total += math.max(0, floor - largestBase);
    }
    return total;
  }

  double _governing(int line, bool neutral) => noncoincident
      ? math.max(_case(line, HvacUse.heating, neutral),
          _case(line, HvacUse.cooling, neutral))
      : _case(line, null, neutral);
  double get line1NeutralVa => _governing(1, true);
  double get line2NeutralVa => _governing(2, true);
  double get amps => math.max(line1NeutralVa, line2NeutralVa) / 120;
  double get highestLineAmps =>
      math.max(_governing(1, false), _governing(2, false)) / 120;
  double get line1Amps => _governing(1, false) / 120;
  double get line2Amps => _governing(2, false) / 120;
  double neutralContribution(DwellingNeutralLoad load) {
    final c = connection(load);
    if (c == NeutralConnection.lineToLine) return 0;
    return c == NeutralConnection.cookingDryer
        ? load.sharedNeutralVa!
        : load.va;
  }
}

import 'dart:math' as math;
import 'saved_bend_result.dart';
import 'bender_fit.dart' as fit;
import 'kick_angle_options.dart';
import 'rigid_conduit_allowances.dart';
import 'package:flutter/material.dart';
import 'package:collection/collection.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as bending_data;
import 'package:pipe_and_wire_clean/box_layout_mode.dart';

class RackKickAngleOption extends KickAngleOption {
  final List<SavedPipeResult> pipes;
  final double stubLength;
  RackKickAngleOption({required double angle, required this.pipes, required this.stubLength,
    required double curveGap, required double straightAfterKick,
    required List<fit.BenderFitFinding> findings})
      : super(angle: angle, markA: pipes.first.markA, markB: pipes.first.markB,
          cutLength: pipes.first.markC, curveGap: curveGap,
          straightAfterKick: straightAfterKick, findings: findings);
}

enum RackCalcMode {
  kick90,
  parallel90,
  offset,
  rollingOffset,
  parallelOffset,
  parallelRollingOffset
}

enum Kick90RackStyle {
  parallel,
  perpendicular,
  sameAngle,
  sameStart,
  sameAngleSamePlane,
  sameStartSamePlane
}

enum RunSegmentType { straight, bend, fitting }

typedef RackFloorElevation = ({
  double top,
  double bottom,
  double? backOfDown90,
  double? backOfUp90,
});

class RunSegment {
  final List<String>? pipeIds;
  final List<String>? stockKeys;
  final SavedBendResult? savedResult;
  final Object id;
  final RunSegmentType type;
  final String label;
  final double length;
  final double degrees;
  final double? stub; // Original bend input; Kick stub is outgoing in the Hub.
  final double? leg; // Original bend input; Kick leg is incoming in the Hub.
  final bool? _kick90;
  bool get isKick90 => _kick90 ??
      (savedResult?.settings['view'] == 'kick90' || label == 'Kick 90');
  /// Older Kick stages stored stub + leg as length, but omitted the leg field.
  /// Prefer the frozen input; never use the currently edited bend's measurements.
  double? get _storedLeg {
    if (leg != null) return leg;
    if (isKick90) {
      final savedLeg = savedResult?.inputs['Kick leg'];
      if (savedLeg != null) return savedLeg;
      if (stub != null && length >= stub!) return length - stub!;
    }
    return null;
  }
  double get riserLength => riserCuts.fold(0.0, (total, cut) => total + cut);
  double? get distanceBefore90 =>
      isKick90 ? _storedLeg : (stub == null ? null : stub! + riserLength);
  double? get distanceAfter90 => isKick90
      ? (stub ?? savedResult?.inputs['Kick stub'])
      : _storedLeg;
  bool get has90Corner => type == RunSegmentType.bend && distanceBefore90 != null &&
      (degrees == 90 || isKick90);
  bool get isSameAnglePlaneChange =>
      isKick90 && savedResult?.settings['kickStyle'] == 'sameAngle';
  bool get isMatchBendPlaneChange =>
      isKick90 && savedResult?.settings['kickStyle'] == 'sameStart';
  bool get isWallPlaneKick => isSameAnglePlaneChange || isMatchBendPlaneChange;
  double? get matchBendRun => isMatchBendPlaneChange
      ? savedResult!.inputs['Match bend distance'] : null;
  bool get wallKickDrops => savedResult?.settings['kickVertical'] == 'down';
  bool get hasMatchingBoxStartMarks {
    final pipes = savedResult?.pipes;
    if (!isBoxTransition || pipes == null || pipes.length < 2) return false;
    final first = pipes.first;
    return pipes.every((pipe) =>
        RackState.inchFmt(pipe.markA) == RackState.inchFmt(first.markA) &&
        RackState.inchFmt(pipe.markC) == RackState.inchFmt(first.markC) &&
        pipe.measureFromTail == first.measureFromTail);
  }
  String? get wallKickTurn =>
      savedResult?.settings['kickTurnArrow'] ?? direction ??
      savedResult?.settings['kickDirection'];
  final String? direction; // 'left', 'right', 'up', 'down'
  // Support stations follow the entered before/after-90 distances, not cut
  // length (which includes bend gain). Marks and material cuts stay unchanged.
  double get supportLength => has90Corner && distanceAfter90 != null
      ? distanceBefore90! + distanceAfter90! : length;
  double inSupportOffset; // Distance from back of 90 (incoming)
  double outSupportOffset; // Distance from back of 90 (outgoing)
  final bool isBoxTransition;
  final List<double> riserCuts;
  final int multiplier; // Number of conduits in this segment
  final Map<String, int>
      materials; // DEPRECATED: Use RackState.projectMaterialSummary

  RunSegment({
    List<String>? pipeIds,
    List<String>? stockKeys,
    bool? kick90,
    this.savedResult,
    Object? id,
    required this.type,
    required this.label,
    this.length = 0.0,
    this.degrees = 0.0,
    this.stub,
    this.leg,
    this.direction,
    this.inSupportOffset = 24.0,
    this.outSupportOffset = 24.0,
    this.isBoxTransition = false,
    this.multiplier = 1,
    this.materials = const {},
    List<double> riserCuts = const [],
  }) : riserCuts = List.unmodifiable(riserCuts),
       stockKeys = stockKeys == null ? null : List.unmodifiable(stockKeys),
       pipeIds = pipeIds == null ? null : List.unmodifiable(pipeIds),
       _kick90 = kick90, id = id ?? Object();

  static const stockStickLength = 120.0;

  Map<String, Object?> toProjectJson(int stageId) => {
    'id': stageId, 'type': type.name, 'label': label, 'length': length,
    'degrees': degrees, 'stub': stub, 'leg': leg, 'direction': direction,
    'inSupport': inSupportOffset, 'outSupport': outSupportOffset,
    'boxTransition': isBoxTransition, 'multiplier': multiplier, 'kick': isKick90,
    'riserCuts': riserCuts, 'pipeIds': pipeIds,
    if (stockKeys != null) 'stockKeys': stockKeys,
    if (savedResult != null) 'result': savedResult!.toJson(),
  };

  factory RunSegment.fromProjectJson(Map<String, dynamic> data, Object stageId) {
    final multiplier = data['multiplier'] as int;
    final length = (data['length'] as num).toDouble();
    final ids = (data['pipeIds'] as List?)?.cast<String>();
    final stockKeys = (data['stockKeys'] as List?)?.cast<String>();
    final cuts = (data['riserCuts'] as List).map((cut) => (cut as num).toDouble()).toList();
    if (multiplier < 1 || multiplier > 24 || length < 0 ||
        (stockKeys != null && (stockKeys.length != multiplier ||
            stockKeys.any((key) => key.isEmpty || key.length > 80))) ||
        (ids != null && (ids.length != multiplier || ids.toSet().length != ids.length)) ||
        cuts.any((cut) => cut <= 0 || cut > stockStickLength)) {
      throw const FormatException('Invalid rack stage.');
    }
    final saved = data['result'] == null ? null :
        SavedBendResult.fromJson(data['result'] as Map<String, dynamic>);
    if (saved != null) {
      RackCalcMode.values.byName(saved.mode);
      bending_data.BendingMethod.values.byName(saved.settings['method']!);
      bending_data.OffsetLayoutDirection.values.byName(saved.settings['layout']!);
      int.parse(saved.settings['offsetDirection']!);
      for (final pipe in saved.pipes) {
        BoxLayoutConduitType.values.byName(pipe.conduitType);
      }
      if (!const ['view', 'direction', 'style', 'kickDirection', 'kickVertical',
        'spacingMode', 'enteredSpacing'].every(saved.settings.containsKey) ||
          !const ['Stub', 'Leg', 'Offset height', 'Horizontal roll', 'Bend angle',
            'Distance'].every(saved.inputs.containsKey)) {
        throw const FormatException('Invalid saved bend result.');
      }
    }
    return RunSegment(
      id: stageId, type: RunSegmentType.values.byName(data['type'] as String),
      label: data['label'] as String, length: length,
      degrees: (data['degrees'] as num).toDouble(),
      stub: (data['stub'] as num?)?.toDouble(), leg: (data['leg'] as num?)?.toDouble(),
      direction: data['direction'] as String?,
      inSupportOffset: (data['inSupport'] as num).toDouble(),
      outSupportOffset: (data['outSupport'] as num).toDouble(),
      isBoxTransition: data['boxTransition'] as bool, multiplier: multiplier,
      kick90: data['kick'] as bool, riserCuts: cuts, pipeIds: ids, stockKeys: stockKeys,
      savedResult: saved,
    );
  }

  Object pipePathAt(int index) {
    final ids = pipeIds;
    return ids != null && index < ids.length ? ids[index] : index;
  }

  int stockStickCountAt(int index) {
    final pipes = savedResult?.pipes;
    final cut = pipes != null && index < pipes.length
        ? pipes[index].markC : length - riserLength;
    if (!cut.isFinite || cut <= 0.001) return 0;
    return riserCuts.length + (savedResult?.panelStraightCuts.length ?? 0) +
        math.max(1, ((cut - 0.001) / stockStickLength).ceil());
  }

  RunSegment copyWith({
    String? label,
    double? length,
  }) {
    return RunSegment(
      kick90: isKick90,
      pipeIds: pipeIds,
      stockKeys: stockKeys,
      savedResult: savedResult,
      id: id,
      type: type,
      label: label ?? this.label,
      length: length ?? this.length,
      degrees: degrees,
      stub: stub,
      leg: leg,
      direction: direction,
      inSupportOffset: inSupportOffset,
      outSupportOffset: outSupportOffset,
      isBoxTransition: isBoxTransition,
      multiplier: multiplier,
      materials: materials,
      riserCuts: riserCuts,
    );
  }
}

class MaterialSummary {
  final int sticks;
  final int couplings;
  final int fittings;
  final double footage;
  final double cutFootage;

  MaterialSummary({
    this.sticks = 0,
    this.couplings = 0,
    this.fittings = 0,
    this.footage = 0.0,
    this.cutFootage = 0.0,
  });
}

/// Best-fit decreasing estimate of 10-foot stock. Full sticks cannot be
/// shared; shorter cuts can reuse stock only within the same size and material.
class _StockCutPool {
  final _cuts = <Object, List<double>>{};
  int _fullSticks = 0;
  double inches = 0;

  void add(Object key, double length) {
    if (!length.isFinite || length <= .001) return;
    inches += length;
    final full = (length / RunSegment.stockStickLength).floor();
    final remainder = length - full * RunSegment.stockStickLength;
    _fullSticks += full;
    if (remainder > .001) {
      (_cuts[key] ??= []).add(remainder);
    }
  }

  int get sticks {
    var total = _fullSticks;
    for (final cuts in _cuts.values) {
      final remaining = <double>[];
      for (final cut in [...cuts]..sort((a, b) => b.compareTo(a))) {
        var best = -1;
        for (var i = 0; i < remaining.length; i++) {
          if (remaining[i] + .001 >= cut &&
              (best < 0 || remaining[i] < remaining[best])) best = i;
        }
        if (best < 0) {
          remaining.add(RunSegment.stockStickLength - cut);
        } else {
          remaining[best] -= cut;
        }
      }
      total += remaining.length;
    }
    return total;
  }
}

class ConduitData {
  String id = UniqueKey().toString();
  String size = '0.75';
  BoxLayoutConduitType conduitType = BoxLayoutConduitType.emt;
  double markA = 0.0;
  double markB = 0.0;
  double markC = 0.0;
  double markD = 0.0;
  double ol = 0.0;
  double angle = 30.0;
  bool measureFromTail = false;
  RigidConduitAllowances allowances = const RigidConduitAllowances();
  bool allowanceNeedsReview = false;

  // Bender override for individual pipe results
  String? benderBrand;
  double? benderGain;
  double? benderTakeup;
  double? benderCLR;
  double? pipeOD;
  bool benderOverridden = false;

  ConduitData({required this.size, required this.conduitType});
}

class RackState extends ChangeNotifier {
  RackState();

  SavedBendResult captureResult(Map<String, String> presentation,
      {double? panelBentDrop, List<double> panelStraightCuts = const []}) {
    final fromTail = panelBentDrop == null ? null :
        _parallel90FromTail(panelBentDrop, preferTail: current.measureFromTail);
    return SavedBendResult(
      mode: calcMode.name,
      panelStraightCuts: panelStraightCuts,
      pipes: _allConduits.indexed.map((entry) {
        final (index, p) = entry;
        final takeup = p.benderTakeup ?? benderTakeup;
        return SavedPipeResult(
          size: p.size, conduitType: p.conduitType.name,
          markA: fromTail == null ? p.markA :
              (fromTail ? panelBentDrop! : parallel90Stub) + _parallel90Progression(index) - takeup,
          markB: p.markB,
          markC: panelBentDrop == null ? p.ol : p.ol - (parallel90Leg - panelBentDrop),
          markD: p.markD, angle: p.angle, measureFromTail: fromTail ?? p.measureFromTail,
          bender: p.benderBrand ?? benderBrand, gain: p.benderGain ?? benderGain,
          takeup: takeup, clr: p.benderCLR ?? kickCLR,
          od: p.pipeOD ?? kickPipeOD,
          startAllowance: p.allowances.start, endAllowance: p.allowances.end);
      }).toList(),
      progression: _pipeProgressionOffsets,
      inputs: {'Stub': parallel90Stub, 'Leg': parallel90Leg,
        'Kick stub': kickStubLength, 'Kick leg': kickLegLength,
        'Kick height': kickHeight, 'Kick angle': kickAngle,
        'Match bend distance': kickMatchBendDistance,
        'Distance': offsetDistance, 'Offset height': offsetHeight,
        'Horizontal roll': offsetHorizontal, 'Overall length': overallLength,
        'Bend angle': bendAngle, 'Spacing': centerToCenterSpacing},
      settings: {...presentation,
        if (benderFitWarningFor(panelBentDrop: panelBentDrop) case final warning?) 'benderFitWarning': warning,
        if (kickClearanceWarning != null) 'kickClearanceWarning': kickClearanceWarning!,
        if (parallel90ClearanceWarning != null)
          'parallel90ClearanceWarning': parallel90ClearanceWarning!,
        'direction': _parallel90Direction,
        'offsetDirection': '$_offsetDirectionSign', 'fromBox': '$_isFromBox',
        'fullStick': '$_isFullStick', 'method': bendingMethod.name,
        'arrow': '$isArrowMethod', 'reverse': '$isBenderDirectionReversed',
        'layout': offsetLayoutDirection.name, 'kickStyle': _kick90RackStyle.name});
  }

  /// Isolated presentation state. No formula, bender lookup, or input setter runs.
  RackState.fromSavedResult(SavedBendResult saved) {
    _allConduits.clear();
    for (final p in saved.pipes) {
      _allConduits.add(ConduitData(size: p.size,
          conduitType: BoxLayoutConduitType.values.byName(p.conduitType))
        ..markA = p.markA ..markB = p.markB ..ol = p.markC ..markD = p.markD
        ..angle = p.angle ..measureFromTail = p.measureFromTail
        ..allowances = RigidConduitAllowances(start: p.startAllowance, end: p.endAllowance)
        ..benderBrand = p.bender ..benderGain = p.gain ..benderTakeup = p.takeup
        ..benderCLR = p.clr ..pipeOD = p.od ..benderOverridden = true);
    }
    _calcMode = RackCalcMode.values.byName(saved.mode);
    final inside = int.tryParse(saved.settings['wall90InsidePipe'] ?? '') ?? 0;
    if (inside >= 0 && inside < _allConduits.length) _selectedPipeIndex = inside;
    _pipeProgressionOffsets = List.of(saved.progression);
    _parallel90Direction = saved.settings['direction']!;
    _offsetDirectionSign = int.parse(saved.settings['offsetDirection']!);
    _isFromBox = saved.settings['fromBox'] == 'true';
    _savedBoxRiser = saved.settings.containsKey('boxRiserCuts');
    _isFullStick = saved.settings['fullStick'] == 'true';
    parallel90Stub = saved.inputs['Stub']!;
    parallel90Leg = saved.inputs['Leg']!;
    bendingMethod = bending_data.BendingMethod.values.byName(saved.settings['method']!);
    isArrowMethod = saved.settings['arrow'] == 'true';
    isBenderDirectionReversed = saved.settings['reverse'] == 'true';
    offsetLayoutDirection = bending_data.OffsetLayoutDirection.values.byName(saved.settings['layout']!);
    _kick90RackStyle = Kick90RackStyle.values.byName(saved.settings['kickStyle'] ?? 'parallel');
    kickStubLength = saved.inputs['Kick stub'] ?? 0;
    kickHeight = saved.inputs['Kick height'] ?? 0;
    kickAngle = saved.inputs['Kick angle'] ?? 30;
    kickLegLength = saved.inputs['Kick leg'] ?? 0;
    kickMatchBendDistance = saved.inputs['Match bend distance'] ?? 0;
    offsetDistance = saved.inputs['Distance'] ?? 0;
    offsetHeight = saved.inputs['Offset height'] ?? 0;
    offsetHorizontal = saved.inputs['Horizontal roll'] ?? 0;
    overallLength = saved.inputs['Overall length'] ?? 0;
    bendAngle = saved.inputs['Bend angle'] ?? 30;
    centerToCenterSpacing = saved.inputs['Spacing'] ?? 0;
    if (_allConduits.firstOrNull case final first?) {
      benderBrand = first.benderBrand;
      benderTakeup = first.benderTakeup ?? 0;
      benderGain = first.benderGain ?? 0;
      kickCLR = first.benderCLR ?? 0;
      kickPipeOD = first.pipeOD ?? 0;
      kickSize = first.size;
    }
  }

  /// An isolated calculation with only the history preceding the edited bend.
  RackState? draftForBendEdit(Object stageId) {
    final index = segmentIndex(stageId);
    if (index == null || isSharedStage(stageId)) return null;
    final saved = _runSequence[index].savedResult;
    if (saved == null || _runSequence[index].type != RunSegmentType.bend) return null;
    final draft = RackState.fromSavedResult(saved);
    draft._runSequence.addAll(_runSequence.take(index).map((s) => s.copyWith()));
    draft._startingRackAboveFloor = _startingRackAboveFloor;
    draft._startingBoxAboveFloor = _startingBoxAboveFloor;
    draft._floorStrutToTop = _floorStrutToTop;
    draft._supportDepth = _supportDepth;
    draft._distanceFromBox = _distanceFromBox;
    draft._distanceFromWall = _distanceFromWall;
    draft._measureToTop = _measureToTop;
    draft._parallel90IncomingWallKick = draft.wallKickAtRunEnd;
    return draft;
  }

  /// Replace one bend atomically. Later snapshots remain explicit review items,
  /// rather than silently claiming their old box heights/marks were recomputed.
  bool applyBendEdit(Object stageId, RunSegment replacement) {
    final index = segmentIndex(stageId);
    if (index == null || isSharedStage(stageId) ||
        replacement.type != RunSegmentType.bend || replacement.savedResult == null ||
        !replacement.length.isFinite || replacement.length <= 0) return false;
    final old = _runSequence[index];
    if (old.type != RunSegmentType.bend || old.savedResult == null ||
        replacement.savedResult!.pipes.length != old.savedResult!.pipes.length) return false;
    final updated = RunSegment(id: old.id, pipeIds: old.pipeIds, stockKeys: old.stockKeys,
      type: old.type, label: old.label, savedResult: replacement.savedResult,
      length: replacement.length, degrees: replacement.degrees,
      stub: replacement.stub, leg: replacement.leg, direction: replacement.direction,
      kick90: replacement.isKick90, multiplier: old.multiplier,
      isBoxTransition: old.isBoxTransition, riserCuts: replacement.riserCuts,
      inSupportOffset: old.inSupportOffset, outSupportOffset: old.outSupportOffset);
    _adjustSupportsForStage(index, updated.supportLength - old.supportLength,
      moveDownstream: true);
    _runSequence[index] = updated;
    if (index == 0 && old.isBoxTransition && old.stub != null && updated.stub != null) {
      final riseChange = updated.stub! - old.stub!;
      if (_startingRackAboveFloor != null) _startingRackAboveFloor = _startingRackAboveFloor! + riseChange;
      _distanceFromBox += riseChange;
    }
    for (var i = index + 1; i < _runSequence.length; i++) {
      final stage = _runSequence[i];
      final saved = stage.savedResult;
      if (saved == null) continue;
      final review = SavedBendResult(mode: saved.mode, pipes: saved.pipes,
        progression: saved.progression, inputs: saved.inputs,
        panelStraightCuts: saved.panelStraightCuts,
        settings: {...saved.settings, 'needsReview': 'Step ${index + 1} changed. Review this bend and its box/panel height.'});
      _runSequence[i] = RunSegment(id: stage.id, pipeIds: stage.pipeIds, stockKeys: stage.stockKeys,
        type: stage.type, label: stage.label, savedResult: review,
        length: stage.length, degrees: stage.degrees, stub: stage.stub, leg: stage.leg,
        direction: stage.direction, kick90: stage.isKick90,
        multiplier: stage.multiplier, isBoxTransition: stage.isBoxTransition,
        riserCuts: stage.riserCuts, inSupportOffset: stage.inSupportOffset,
        outSupportOffset: stage.outSupportOffset);
    }
    _autoUpdateSupports();
    notifyListeners();
    return true;
  }

  Map<String, Object?> toProjectJson(int Function(Object) idForStage) => {
    'current': captureResult({}).toJson(),
    'currentPipes': [
      for (final (index, pipe) in _allConduits.indexed) {
        'id': pipe.id,
        'markC': pipe.markC,
        'brand': pipe.benderBrand,
        'gain': pipe.benderGain,
        'takeup': pipe.benderTakeup,
        'clr': pipe.benderCLR,
        'pipeOD': pipe.pipeOD,
        'layoutOD': _pipeODs[index],
        'override': pipe.benderOverridden,
      },
    ],
    'selectedPipe': _selectedPipeIndex,
    'stages': _runSequence.map((stage) => stage.toProjectJson(idForStage(stage.id))).toList(),
    'supports': [
      for (final station in _supportPositions) [station, _supportLabels[station]],
    ],
    'sharedStages': _sharedStageIds.map(idForStage).toList(),
    'sharedSupportEnd': _sharedSupportEnd,
    'authoredSupports': _hasAuthoredSupports,
    'authoredStages': _authoredSupportStages.map(idForStage).toList(),
    'rackFloor': _startingRackAboveFloor,
    'boxFloor': _startingBoxAboveFloor,
    'strutTop': _floorStrutToTop,
    'supportDepth': _supportDepth,
    'distanceFromBox': _distanceFromBox,
    'distanceFromWall': _distanceFromWall,
    'measureToTop': _measureToTop,
    'boxSpacing': boxSpacing,
    'kickSize': kickSize,
    'benderBrand': benderBrand,
    'gain': benderGain,
    'takeup': benderTakeup,
    'clr': kickCLR,
    'od': kickPipeOD,
  };

  factory RackState.fromProjectJson(Map<String, dynamic> data) {
    final result = SavedBendResult.fromJson(data['current'] as Map<String, dynamic>);
    final pipes = (data['currentPipes'] as List).cast<Map<String, dynamic>>();
    final ids = pipes.map((pipe) => pipe['id'] as String).toList();
    final selected = data['selectedPipe'] as int;
    if (ids.length != result.pipes.length || ids.toSet().length != ids.length ||
        selected < 0 || selected >= ids.length) {
      throw const FormatException('Invalid rack pipe selection.');
    }
    final stages = <RunSegment>[];
    final stageIds = <int>{};
    for (final raw in (data['stages'] as List)) {
      final entry = raw as Map<String, dynamic>;
      final id = entry['id'] as int;
      if (id < 0 || !stageIds.add(id)) {
        throw const FormatException('Invalid rack stage ID.');
      }
      stages.add(RunSegment.fromProjectJson(entry, id));
    }
    final supports = <double, String?>{};
    for (final raw in (data['supports'] as List)) {
      final entry = raw as List;
      final station = (entry[0] as num).toDouble();
      if (entry.length != 2 || station < 0 || supports.containsKey(station)) {
        throw const FormatException('Invalid support position.');
      }
      supports[station] = entry[1] as String?;
    }
    final shared = (data['sharedStages'] as List).cast<int>();
    if (!shared.every(stageIds.contains)) {
      throw const FormatException('Invalid shared rack stages.');
    }
    final snapshot = RackState.fromSavedResult(result)
      .._selectedPipeIndex = selected
      .._kick90RackStyle = Kick90RackStyle.values.byName(result.settings['kickStyle']!)
      ..kickStubLength = result.inputs['Kick stub']!
      ..kickHeight = result.inputs['Kick height']!
      ..kickAngle = result.inputs['Kick angle']!
      ..kickLegLength = result.inputs['Kick leg']!
      ..kickMatchBendDistance = result.inputs['Match bend distance']!
      ..offsetDistance = result.inputs['Distance']!
      ..offsetHeight = result.inputs['Offset height']!
      ..offsetHorizontal = result.inputs['Horizontal roll']!
      ..overallLength = result.inputs['Overall length']!
      ..bendAngle = result.inputs['Bend angle']!
      ..centerToCenterSpacing = result.inputs['Spacing']!
      .._runSequence.addAll(stages)
      .._supportPositions.addAll(supports.keys.toList()..sort())
      .._supportLabels.addAll({
        for (final entry in supports.entries)
          if (entry.value != null) entry.key: entry.value!,
      })
      .._sharedStageIds.addAll(shared)
      .._sharedSupportEnd = (data['sharedSupportEnd'] as num).toDouble()
      .._hasAuthoredSupports = data['authoredSupports'] as bool
      .._authoredSupportStages.addAll((data['authoredStages'] as List)
          .cast<int>().where(stageIds.contains))
      .._startingRackAboveFloor = (data['rackFloor'] as num?)?.toDouble()
      .._startingBoxAboveFloor = (data['boxFloor'] as num?)?.toDouble()
      .._floorStrutToTop = data['strutTop'] as bool?
      .._supportDepth = (data['supportDepth'] as num).toDouble()
      .._distanceFromBox = (data['distanceFromBox'] as num).toDouble()
      .._distanceFromWall = (data['distanceFromWall'] as num).toDouble()
      .._measureToTop = data['measureToTop'] as bool
      ..boxSpacing = (data['boxSpacing'] as num).toDouble()
      ..kickSize = data['kickSize'] as String
      ..benderBrand = data['benderBrand'] as String?
      ..benderGain = (data['gain'] as num).toDouble()
      ..benderTakeup = (data['takeup'] as num).toDouble()
      ..kickCLR = (data['clr'] as num).toDouble()
      ..kickPipeOD = (data['od'] as num).toDouble();
    snapshot._pipeODs = {};
    for (final (index, pipe) in snapshot._allConduits.indexed) {
      final stored = pipes[index];
      pipe
        ..id = ids[index]
        ..markC = (stored['markC'] as num).toDouble()
        ..benderBrand = stored['brand'] as String?
        ..benderGain = (stored['gain'] as num?)?.toDouble()
        ..benderTakeup = (stored['takeup'] as num?)?.toDouble()
        ..benderCLR = (stored['clr'] as num?)?.toDouble()
        ..pipeOD = (stored['pipeOD'] as num?)?.toDouble()
        ..benderOverridden = stored['override'] as bool;
      if (stored['layoutOD'] case final num od) {
        snapshot._pipeODs[index] = od.toDouble();
      }
    }
    return snapshot;
  }
  final List<ConduitData> _allConduits = [
    ConduitData(size: '0.5', conduitType: BoxLayoutConduitType.emt),
  ];

  List<ConduitData> get allConduits => _allConduits;

  RackCalcMode _calcMode = RackCalcMode.parallel90;
  RackCalcMode get calcMode => _calcMode;

  Kick90RackStyle _kick90RackStyle = Kick90RackStyle.parallel;
  Kick90RackStyle get kick90RackStyle => _kick90RackStyle;

  int _selectedPipeIndex = 0;
  int get selectedPipeIndex => _selectedPipeIndex;

  ConduitData get current => _allConduits[_selectedPipeIndex];

  // Logic states
  bool _isFromBox = false;
  bool _savedBoxRiser = false;
  bool get isFromBox => _isFromBox;

  void setIsFromBox(bool val) {
    if (_isFromBox == val) return;
    _isFromBox = val;
    if (_calcMode == RackCalcMode.parallel90) _recalculate();
    notifyListeners();
  }

  double _distanceFromBox = 0.0;
  double get distanceFromBox => _distanceFromBox;

  bool _measureToTop = true;
  bool get measureToTop => _measureToTop;

  double _supportDepth = 1.625; // Default to 1-5/8"
  double get supportDepth => _supportDepth;

  double _distanceFromWall = 0.0;
  double get distanceFromWall => _distanceFromWall;

  bool _isFullStick = false;
  bool get isFullStick => _isFullStick;

  int _offsetDirectionSign = 0; // -1: left, 0: up, 1: right
  int get offsetDirectionSign => _offsetDirectionSign;

  String _parallel90Direction = 'right';

  // Shared inputs
  double offsetDistance = 0.0;
  double offsetHeight = 0.0;
  double offsetHorizontal = 0.0;
  double overallLength = 0.0;
  double bendAngle = 30.0;
  double centerToCenterSpacing = 0.0;
  double boxSpacing = 0.0;

  // Kick90 specific inputs
  double kickStubLength = 0.0;
  double kickHeight = 0.0;
  double kickAngle = 30.0;
  double kickLegLength = 0.0;
  double kickMatchBendDistance = 0.0;

  // Bender Data
  String? benderBrand;
  double benderGain = 0.0;
  double benderTakeup = 0.0;
  double kickCLR = 0.0;
  double kickPipeOD = 0.0;
  String kickSize = '0.5';

  bending_data.BendingMethod bendingMethod = bending_data.BendingMethod.notch;
  bool isArrowMethod = false;
  bool isBenderDirectionReversed = false;
  bending_data.OffsetLayoutDirection offsetLayoutDirection =
      bending_data.OffsetLayoutDirection.towardObstruction;

  // Parallel 90 specific inputs
  double parallel90Stub = 0.0;
  double parallel90Leg = 0.0;

  // Spacing helper
  List<double> _pipeProgressionOffsets = [0.0];
  List<double> get pipeProgressionOffsets => _pipeProgressionOffsets;
  Map<int, double> _pipeODs = {0: 0.706};

  // --- Run Planner Sequence ---
  final List<RunSegment> _runSequence = [];
  final Set<Object> _sharedStageIds = {};
  double _sharedSupportEnd = -1;
  bool isSharedStage(Object id) => _sharedStageIds.contains(id);
  bool isSharedSupport(double position) => position <= _sharedSupportEnd;

  /// A branch owns its calculation state and downstream supports. Shared
  /// upstream stages are immutable snapshots with the same identities.
  RackState forkBranch(List<int> indices) {
    if (indices.isEmpty || indices.toSet().length != indices.length ||
        indices.any((i) => i < 0 || i >= _allConduits.length)) {
      throw ArgumentError('Choose distinct pipes for the branch.');
    }
    final child = RackState.fromSavedResult(captureResult({}));
    child.kickStubLength = kickStubLength;
    child.kickLegLength = kickLegLength;
    child.kickHeight = kickHeight;
    child.kickAngle = kickAngle;
    child.kickMatchBendDistance = kickMatchBendDistance;
    child._kick90RackStyle = _kick90RackStyle;
    child.offsetDistance = offsetDistance;
    child.offsetHeight = offsetHeight;
    child.offsetHorizontal = offsetHorizontal;
    child.overallLength = overallLength;
    child.bendAngle = bendAngle;
    child.centerToCenterSpacing = centerToCenterSpacing;
    child.boxSpacing = boxSpacing;
    child.benderBrand = benderBrand;
    child.benderGain = benderGain;
    child.benderTakeup = benderTakeup;
    child.kickCLR = kickCLR;
    child.kickPipeOD = kickPipeOD;
    child.kickSize = kickSize;
    child._distanceFromBox = _distanceFromBox;
    child._measureToTop = _measureToTop;
    child._supportDepth = _supportDepth;
    child._distanceFromWall = _distanceFromWall;
    child._startingBoxAboveFloor = _startingBoxAboveFloor;
    child._startingRackAboveFloor = _startingRackAboveFloor;
    child._floorStrutToTop = _floorStrutToTop;
    for (int i = 0; i < _allConduits.length; i++) {
      child._allConduits[i].id = _allConduits[i].id;
    }
    child.changeContinuingPipes(indices, [for (final i in indices) _allConduits[i].size]);
    child._pipeProgressionOffsets = [for (final i in indices)
      _pipeProgressionOffsets[i] - _pipeProgressionOffsets[indices.first]];
    child._pipeODs = {for (int i = 0; i < indices.length; i++) i: _pipeODs[indices[i]] ?? 0};
    child._runSequence.addAll(_runSequence.map((stage) => stage.copyWith()));
    child._supportPositions.addAll(_supportPositions.where((p) => p <= supportRunLength));
    child._supportLabels.addAll(Map.fromEntries(_supportLabels.entries.where((e) => e.key <= supportRunLength)));
    child._isFromBox = false;
    for (final branch in [this, child]) {
      branch._sharedStageIds.addAll(_runSequence.map((stage) => stage.id));
      branch._sharedSupportEnd = supportRunLength;
      branch._hasAuthoredSupports = true;
      branch._authoredSupportStages.addAll(branch._runSequence.map((stage) => stage.id));
    }
    return child;
  }
  List<RunSegment> get runSequence => _runSequence;

  int? segmentIndex(Object? id) {
    if (id == null) return null;
    final index = _runSequence.indexWhere((segment) => segment.id == id);
    return index < 0 ? null : index;
  }

  final Map<Object, Object> _committedBendIds = {};

  final List<double> _supportPositions = [];
  final Map<double, String> _supportLabels = {};
  final Set<Object> _authoredSupportStages = {};
  bool _hasAuthoredSupports = false;

  VoidCallback captureSupportUndo() {
    final positions = List<double>.of(_supportPositions);
    final labels = Map<double, String>.of(_supportLabels);
    final stages = Set<Object>.of(_authoredSupportStages);
    final authored = _hasAuthoredSupports;
    final offsets = {
      for (final stage in _runSequence)
        stage: (stage.inSupportOffset, stage.outSupportOffset),
    };
    return () {
      _supportPositions
        ..clear()
        ..addAll(positions);
      _supportLabels
        ..clear()
        ..addAll(labels);
      _authoredSupportStages
        ..clear()
        ..addAll(stages);
      _hasAuthoredSupports = authored;
      for (final entry in offsets.entries) {
        entry.key.inSupportOffset = entry.value.$1;
        entry.key.outSupportOffset = entry.value.$2;
      }
      notifyListeners();
    };
  }

  /// Moves supports in run order without changing any conduit geometry.
  /// False means the requested position would overlap/cross a fixed neighbor.
  bool moveSupport(int index, double position, {bool moveDownstream = false}) {
    if (isSharedSupport(position) ||
        (index >= 0 && index < _supportPositions.length && isSharedSupport(_supportPositions[index]))) return false;
    if (index < 0 || index >= _supportPositions.length ||
        !position.isFinite || position < 0) {
      return false;
    }
    if (index > 0 && position <= _supportPositions[index - 1]) return false;
    if (!moveDownstream && index + 1 < _supportPositions.length &&
        position >= _supportPositions[index + 1]) {
      return false;
    }
    final previous = List<double>.from(_supportPositions);
    final labels = Map<double, String>.from(_supportLabels);
    final delta = position - previous[index];
    if (delta == 0) return true;
    _hasAuthoredSupports = true;
    _authoredSupportStages.addAll(_runSequence.map((s) => s.id));
    _supportLabels.clear();
    for (var i = 0; i < previous.length; i++) {
      final moved = i == index || (moveDownstream && i > index);
      final next = previous[i] + (moved ? delta : 0);
      _supportPositions[i] = next;
      String? label = labels[previous[i]];
      if (moved && label != null && label.contains('Turn')) {
        double start = 0;
        for (final segment in _runSequence) {
          final end = start + segment.supportLength;
          final wasPlanned = _isPlannedCornerSupport(segment, end, previous[i],
              label);
          if (segment.has90Corner &&
              (wasPlanned || (previous[i] >= start && previous[i] <= end))) {
            final corner = start + segment.distanceBefore90!;
            final staysOnLeg = next > start && (wasPlanned || next < end) &&
                (label!.contains('Before') ? next < corner : next > corner);
            if (!staysOnLeg) {
              label = 'Support';
              break;
            }
            if (label!.contains('Before')) {
              segment.inSupportOffset = corner - next;
              label = 'Support (Before Turn) | ${inchFmt(segment.inSupportOffset)} | ${inchFmt(next - start)} from last coupling';
            } else {
              segment.outSupportOffset = next - corner;
              label = 'Support (After Turn) | ${inchFmt(segment.outSupportOffset)} | from back of 90';
            }
            break;
          }
          start = end;
        }
      } else if (label != null && label.startsWith('Support | ')) {
        final gap = next - (i == 0 ? 0 : _supportPositions[i - 1]);
        label = 'Support | ${inchFmt(gap)}';
      } else if (moved && label != null && label.contains(' | ')) {
        final parts = label.split(' | ');
        parts[1] = inchFmt(parseInches(parts[1]) + delta);
        label = parts.take(2).join(' | ');
      }
      if (label != null) _supportLabels[next] = label;
    }
    notifyListeners();
    return true;
  }

  List<double> get supportPositions => _supportPositions;
  bool insertSupportAfter(double anchor, double distance, {required bool moveDownstream}) {
    final index = _supportPositions.indexOf(anchor);
    final position = anchor + distance;
    if (index < 0 || !distance.isFinite || distance <= 0 || isSharedSupport(position)) return false;
    if (index + 1 < _supportPositions.length) {
      final next = _supportPositions[index + 1];
      if (!moveDownstream && position >= next) return false;
      if (moveDownstream && !moveSupport(index + 1, next + distance, moveDownstream: true)) return false;
    }
    addPlannedSupport(position);
    return true;
  }
  bool get hubStartsAtBox {
    if (_runSequence.isEmpty || _runSequence.first.type == RunSegmentType.straight) {
      return _isFromBox;
    }
    return _runSequence.first.isBoxTransition;
  }

  void addInitialHubSupport() {
    if (_supportPositions.isNotEmpty) return;
    addSupport(36.0, label: hubStartsAtBox
        ? 'Vertical (from Box)'
        : 'Support (from Run Start)');
  }

  String? getSupportLabel(double pos) {
    if (_supportLabels.containsKey(pos)) return _supportLabels[pos];

    // Default labels for code-required locations
    if (pos == 36.0 && hubStartsAtBox) return 'Support (from Box)';

    return null;
  }

  void addStraightSegment(double lengthInInches,
      {int multiplier = 1, String? customLabel, int? atIndex}) {
    final segment = RunSegment(
      type: RunSegmentType.straight,
      pipeIds: _stagePipeIds(multiplier),
      stockKeys: _stageStockKeys(multiplier),
      label:
          customLabel ?? (multiplier > 1 ? 'Straight Pipes' : 'Straight Pipe'),
      length: lengthInInches,
      multiplier: multiplier,
    );

    if (atIndex != null && atIndex < _runSequence.length) {
      _runSequence.insert(atIndex + 1, segment);
    } else {
      _runSequence.add(segment);
    }

    recalculateSupports();
    notifyListeners();
  }

  void addBendSegment(
    String name,
    double deg,
    double effectiveLength, {
    SavedBendResult? savedResult,
    Object? commitId,
    int multiplier = 1,
    int? atIndex,
    double? stub,
    double? leg,
    double? gain,
    double? takeup,
    String? direction,
    List<double> riserCuts = const [],
  }) {
    // Recalculating a current result replaces its stage, even after renaming
    // or insertion/removal elsewhere in the run. New bends get a new token.
    final existingIndex = commitId == null ? -1 : _runSequence.indexWhere(
        (stage) => stage.id == _committedBendIds[commitId]);
    final previous = existingIndex < 0 ? null : _runSequence[existingIndex];
    if (previous != null && isSharedStage(previous.id)) return;

    final segment = RunSegment(
      id: previous?.id,
      pipeIds: _stagePipeIds(multiplier),
      stockKeys: _stageStockKeys(multiplier),
      type: RunSegmentType.bend,
      savedResult: savedResult,
      label: previous?.label ?? name,
      kick90: savedResult?.settings['view'] == 'kick90' || name == 'Kick 90',
      degrees: deg,
      length: effectiveLength,
      multiplier: multiplier,
      stub: stub,
      leg: leg,
      direction: direction,
      inSupportOffset: previous?.inSupportOffset ?? 24.0,
      outSupportOffset: previous?.outSupportOffset ?? 24.0,
      isBoxTransition: previous?.isBoxTransition ?? (_isFromBox && _runSequence.isEmpty),
      riserCuts: riserCuts,
    );

    if (commitId != null) _committedBendIds[commitId] = segment.id;
    if (existingIndex >= 0) {
      _runSequence[existingIndex] = segment;
    } else if (atIndex != null && atIndex < _runSequence.length) {
      _runSequence.insert(atIndex + 1, segment);
    } else {
      _runSequence.add(segment);
    }

    recalculateSupports();
    notifyListeners();
  }

  void addFittingSegment(String name, double length, {int? atIndex}) {
    final segment = RunSegment(
      type: RunSegmentType.fitting,
      label: name,
      length: length,
      materials: {"fitting": 1},
    );

    if (atIndex != null && atIndex < _runSequence.length) {
      _runSequence.insert(atIndex + 1, segment);
    } else {
      _runSequence.add(segment);
    }
    _autoUpdateSupports();
    notifyListeners();
  }

  double get supportRunLength => _runSequence.fold(0.0, (sum, s) => sum + s.supportLength);

  double? _startingBoxAboveFloor;
  double? _startingRackAboveFloor;
  bool? _floorStrutToTop;
  double? get startingBoxAboveFloor => _startingBoxAboveFloor;
  double? get startingRackAboveFloor => _startingRackAboveFloor;
  bool get floorStrutToTop => _floorStrutToTop ?? true;
  double? get startingStrutTopAboveFloor {
    final height = _startingRackAboveFloor;
    if (height == null || _floorStrutToTop == null) return null;
    return floorStrutToTop ? height : height + supportDepth;
  }

  void setFloorReference(double? height, {required bool fromBox, bool? strutToTop}) {
    if (height != null && (!height.isFinite || height < 0)) return;
    if (fromBox) {
      _startingBoxAboveFloor = height;
    } else {
      _startingRackAboveFloor = height;
      _floorStrutToTop = strutToTop;
    }
    notifyListeners();
  }

  void setFloorStrutEdge(bool toTop) {
    if (toTop == floorStrutToTop) return;
    var height = _startingRackAboveFloor;
    if (height != null && _floorStrutToTop != null) {
      height += toTop ? supportDepth : -supportDepth;
    }
    setFloorReference(height != null && height < 0 ? null : height,
        fromBox: false, strutToTop: toTop);
  }

  RackFloorElevation? get floorElevation {
    final first = _runSequence.firstOrNull;
    final fromBox = first?.isBoxTransition == true;
    final datum = fromBox ? _startingBoxAboveFloor : _startingRackAboveFloor;
    if (datum == null) return null;

    double diameter(String size, String type) {
      final sizes = type == BoxLayoutConduitType.grc.name
          ? bending_data.grcOD : bending_data.emtOD;
      return sizes[_pipeSizeKey(size)] ?? 0;
    }

    final radii = {
      for (final pipe in _allConduits)
        pipe.id: diameter(pipe.size, pipe.conduitType.name) / 2,
    };
    for (final stage in _runSequence) {
      final saved = stage.savedResult;
      final ids = stage.pipeIds;
      if (saved == null || ids == null) continue;
      for (var i = 0; i < math.min(saved.pipes.length, ids.length); i++) {
        final pipe = saved.pipes[i];
        radii.putIfAbsent(ids[i], () => diameter(pipe.size, pipe.conduitType) / 2);
      }
    }
    final initialIds = first?.pipeIds ?? _allConduits.map((pipe) => pipe.id).toList();
    final baseRadius = initialIds.map((id) => radii[id] ?? 0.0).fold(0.0, math.max);
    final startingPipeBottom = switch (fromBox ? null : _floorStrutToTop) {
      true => datum,
      false => datum + supportDepth,
      null => datum - 2 * baseRadius,
    };
    final centers = {
      for (final entry in radii.entries)
        entry.key: startingPipeBottom + entry.value,
    };
    var vertical = 0;
    for (final stage in _runSequence) {
      if (stage.type == RunSegmentType.fitting) continue;
      final ids = stage.pipeIds ?? _allConduits.map((pipe) => pipe.id).toList();
      if (ids.isEmpty || ids.any((id) => !centers.containsKey(id))) return null;
      final saved = stage.savedResult;
      final kickStyle = saved?.settings['kickStyle'];
      final direction = stage.isKick90 &&
              (kickStyle == 'parallel' || kickStyle == 'perpendicular')
          ? saved?.settings['kickVerticalTurn'] ?? stage.direction
          : saved?.settings['kickTurnArrow'] ?? stage.direction;
      final lateralKickInto90 = stage.isKick90 && vertical == 0 &&
          (direction == 'up' || direction == 'down') &&
          (kickStyle == 'parallel' || kickStyle == 'perpendicular');
      if (stage.isBoxTransition) {
        final rise = double.tryParse(saved?.settings['boxToRack'] ?? '');
        final reference = saved?.settings['boxRackReference'];
        if (rise == null || !rise.isFinite || reference == null) return null;
        final bottom = datum + rise - (reference == 'Top of rack' ? 2 * baseRadius : 0);
        for (final id in ids) {
          centers[id] = bottom + radii[id]!;
        }
      } else if (stage.type == RunSegmentType.straight) {
        for (final id in ids) {
          centers[id] = centers[id]! + vertical * stage.length;
        }
      } else if (stage.isWallPlaneKick &&
          vertical == 0 && (direction == 'left' || direction == 'right')) {
        final height = saved?.inputs['Kick height'];
        if (height == null || !height.isFinite || saved!.progression.length < ids.length) {
          return null;
        }
        for (var i = 0; i < ids.length; i++) {
          final id = ids[i];
          final rise = height + saved.progression[i];
          centers[id] = centers[id]! + (stage.wallKickDrops ? -rise : rise);
        }
      } else if (stage.has90Corner && (!stage.isKick90 || lateralKickInto90)) {
        final before = stage.distanceBefore90!;
        final after = stage.distanceAfter90;
        if (after == null) return null;
        if (vertical != 0 && (direction == 'left' || direction == 'right')) {
          for (final id in ids) {
            centers[id] = centers[id]! + vertical * (before - radii[id]!);
          }
          vertical = 0;
        } else if (vertical == 0 && (direction == 'up' || direction == 'down')) {
          vertical = direction == 'up' ? 1 : -1;
          double insideEdge(String id) => centers[id]! + vertical * radii[id]!;
          final inside = ids.reduce((a, b) =>
              (insideEdge(a) - insideEdge(b)) * vertical >= 0 ? a : b);
          final back = centers[inside]! - vertical * radii[inside]!;
          for (final id in ids) {
            centers[id] = back + vertical * after;
          }
        } else if (vertical != 0 || (direction != 'left' && direction != 'right')) {
          return null;
        }
      } else if (saved?.settings['view'] == 'offset' && vertical == 0) {
        final height = saved?.inputs['Offset height'];
        final sign = saved?.settings['offsetDirection'];
        if (height == null || !height.isFinite || sign == null) return null;
        final rolling = saved!.mode.toLowerCase().contains('rolling');
        final rise = sign == '2' ? -height : (sign == '0' || rolling ? height : 0.0);
        for (final id in ids) {
          centers[id] = centers[id]! + rise;
        }
      } else {
        return null;
      }
    }

    final active = _allConduits.map((pipe) => pipe.id).toList();
    if (active.isEmpty) return null;
    if (vertical != 0) {
      final ends = active.map((id) => centers[id]!);
      return (top: ends.reduce(math.max), bottom: ends.reduce(math.min),
          backOfDown90: null, backOfUp90: null);
    }
    double bottom(String id) => centers[id]! - radii[id]!;
    final lowest = active.reduce((a, b) => bottom(a) <= bottom(b) ? a : b);
    final highest = active.reduce((a, b) =>
        centers[a]! + radii[a]! >= centers[b]! + radii[b]! ? a : b);
    return (
      bottom: bottom(lowest),
      top: active.map((id) => centers[id]! + radii[id]!).reduce(math.max),
      backOfDown90: centers[lowest]! + radii[lowest]!,
      backOfUp90: centers[highest]! - radii[highest]!,
    );
  }

  RunSegment? get wallKickAtRunEnd => wallKickBeforeStage(_runSequence.length);

  RunSegment? wallKickBeforeStage(int index) {
    for (var i = index - 1; i >= 0; i--) {
      final stage = _runSequence[i];
      if (stage.isWallPlaneKick) return stage;
      if (stage.type == RunSegmentType.straight ||
          (stage.has90Corner && !stage.isKick90 && !stage.isBoxTransition &&
              (stage.direction == 'left' || stage.direction == 'right'))) {
        continue;
      }
      return null;
    }
    return null;
  }

  RunSegment? _parallel90IncomingWallKick;
  bool get parallel90OnWall => _parallel90IncomingWallKick != null && !_isFromBox;
  String? get parallel90WallFeedDirection =>
      _parallel90IncomingWallKick?.wallKickTurn;
  bool get _wall90InsideIsLast =>
      (_parallel90Direction == 'up') != (_parallel90IncomingWallKick?.wallKickDrops ?? false);
  int get parallel90InsidePipeIndex =>
      parallel90OnWall && _wall90InsideIsLast && _allConduits.isNotEmpty
          ? _allConduits.length - 1 : 0;

  void beginParallel90Continuation() {
    _parallel90IncomingWallKick = wallKickAtRunEnd;
    _recalculate();
    notifyListeners();
  }

  void addPlannedSupport(double position, {String? label}) {
    if (isSharedSupport(position)) return;
    if (!position.isFinite || position < 0) return;
    _hasAuthoredSupports = true;
    _authoredSupportStages.addAll(_runSequence.map((s) => s.id));
    addSupport(position, label: label);
  }

  void _adjustSupportsForStage(int index, double delta,
      {required bool moveDownstream, bool removing = false}) {
    final start = _runSequence.take(index).fold<double>(0, (sum, s) => sum + s.supportLength);
    final end = start + _runSequence[index].supportLength;
    final previous = List<double>.from(_supportPositions);
    final labels = Map<double, String>.from(_supportLabels);
    _hasAuthoredSupports = true;
    _authoredSupportStages.addAll(_runSequence.map((s) => s.id));
    _supportPositions.clear();
    _supportLabels.clear();
    for (final pos in previous) {
      final inside = (index == 0 ? pos >= start : pos > start) && pos <= end;
      // A shortened stage cannot keep a support beyond its new endpoint while
      // also shifting later supports back through it. The dialog explains this.
      if (moveDownstream && inside && (removing || pos > end + delta)) continue;
      final next = pos + (moveDownstream && pos > end ? delta : 0);
      if (_supportPositions.contains(next)) continue;
      _supportPositions.add(next);
      // References after this point need fresh stage/gap descriptions.
      if (((pos <= start && !(index == 0 && inside)) ||
          (moveDownstream && pos > end)) && labels[pos] != null) {
        _supportLabels[next] = labels[pos]!;
      }
    }
    _supportPositions.sort();
  }

  void updateSegment(int index, {double? length, String? label, bool moveDownstream = false}) {
    if (index < 0 || index >= _runSequence.length) return;
    if (isSharedStage(_runSequence[index].id)) return;
    final old = _runSequence[index];
    if (length != null && length != old.length) {
      _adjustSupportsForStage(index, length - old.length, moveDownstream: moveDownstream);
    }

    _runSequence[index] = old.copyWith(
      label: label,
      length: length,
    );
    _autoUpdateSupports();
    notifyListeners();
  }

  void removeSegment(int index, {bool moveDownstream = false}) {
    if (index >= 0 && index < _runSequence.length && isSharedStage(_runSequence[index].id)) return;
    if (index >= 0 && index < _runSequence.length) {
      _adjustSupportsForStage(index, -_runSequence[index].supportLength,
          moveDownstream: moveDownstream, removing: true);
      _runSequence.removeAt(index);
      _autoUpdateSupports();
      notifyListeners();
    }
  }

  void addSupport(double position, {String? label}) {
    // Prevent exact duplicates
    if (_supportPositions.contains(position)) return;

    _supportPositions.add(position);
    if (label != null) {
      _supportLabels[position] = label;
    }
    _supportPositions.sort();
    notifyListeners();
  }

  void removeSupportsByLabel(String labelPrefix) {
    final List<double> toRemove = [];
    _supportLabels.forEach((pos, label) {
      if (label.startsWith(labelPrefix)) {
        toRemove.add(pos);
      }
    });

    for (final pos in toRemove) {
      _supportPositions.remove(pos);
      _supportLabels.remove(pos);
    }
    notifyListeners();
  }

  void updateSupport(int index, double position, {String? label}) {
    if (index >= 0 && index < _supportPositions.length) {
      final oldPos = _supportPositions[index];
      final oldLabel = _supportLabels[oldPos];
      _supportLabels.remove(oldPos);

      _supportPositions[index] = position;
      final updatedLabel = label ?? oldLabel;
      if (updatedLabel != null) {
        _supportLabels[position] = updatedLabel;
      }
      _supportPositions.sort();
      notifyListeners();
    }
  }

  void removeSupport(int index) {
    if (index >= 0 && index < _supportPositions.length && isSharedSupport(_supportPositions[index])) return;
    if (index >= 0 && index < _supportPositions.length) {
      _hasAuthoredSupports = true;
      _authoredSupportStages.addAll(_runSequence.map((s) => s.id));
      final pos = _supportPositions.removeAt(index);
      _supportLabels.remove(pos);
      notifyListeners();
    }
  }

  bool hasCornerSupport(Object segmentId, {required bool incoming}) =>
      cornerSupportOffset(segmentId, incoming: incoming) != null;

  double? cornerSupportOffset(Object segmentId,
      {required bool incoming, bool includePlanned = false}) {
    final index = segmentIndex(segmentId);
    if (index == null) return null;
    final start = _runSequence.take(index).fold<double>(0, (sum, s) => sum + s.supportLength);
    final stage = _runSequence[index];
    if (!stage.has90Corner) return null;
    final end = start + stage.supportLength;
    final prefix = incoming ? 'Support (Before Turn)' : 'Support (After Turn)';
    final position = _supportPositions.firstWhereOrNull((pos) =>
        ((_supportLabels[pos]?.startsWith(prefix) ?? false) &&
            pos >= start && pos <= end) ||
        (!incoming && includePlanned &&
            _isPlannedCornerSupport(stage, end, pos, _supportLabels[pos])));
    if (position == null) return null;
    return (position - start - stage.distanceBefore90!).abs();
  }

  int? plannedCornerSupportStage(double position) {
    var end = 0.0;
    for (var i = 0; i < _runSequence.length; i++) {
      final stage = _runSequence[i];
      end += stage.supportLength;
      if (_isPlannedCornerSupport(stage, end, position, _supportLabels[position])) {
        return i;
      }
    }
    return null;
  }

  bool _isPlannedCornerSupport(
      RunSegment stage, double end, double position, String? label) {
    if (!stage.has90Corner || stage.isBoxTransition || position <= end ||
        !(label?.startsWith('Support (After Turn)') ?? false)) return false;
    final corner = end - (stage.distanceAfter90 ?? 0);
    if ((position - corner - stage.outSupportOffset).abs() < 0.001) return true;
    return stage.isWallPlaneKick &&
        position == _wallKickOutletSupportStation(_runSequence.indexOf(stage), corner, end);
  }

  bool _incomingSupportIsOnWallKick(RunSegment stage) {
    if (!stage.has90Corner || !stage.isWallPlaneKick) return false;
    if (stage.matchBendRun case final run? when run.isFinite && run > 0) {
      return stage.inSupportOffset <= run;
    }
    final saved = stage.savedResult!;
    final height = saved.inputs['Kick height'] ?? 0;
    final angle = saved.inputs['Kick angle'] ?? 0;
    if (!height.isFinite || height <= 0 ||
        !angle.isFinite || angle <= 0 || angle >= 90) return false;
    final spread = saved.progression.fold(0.0, math.max);
    final slopedRun = (height + spread) / math.tan(angle * math.pi / 180);
    return stage.inSupportOffset <= slopedRun;
  }

  void refreshWallKickSupports() {
    if (!_hasAuthoredSupports && _runSequence.any((stage) => stage.isWallPlaneKick)) {
      recalculateSupports();
    }
  }

  static const _wallCouplingClearance = 6.0;

  double? _wallKickOutletSupportStation(int index, double corner, double end) {
    final target = corner + _runSequence[index].outSupportOffset;
    if (index + 1 == _runSequence.length ||
        _runSequence[index + 1].type == RunSegmentType.fitting) {
      return target <= end ? target : null;
    }
    // Place the first wall support on the kick piece when it has room.
    final lastBeforeCoupling = end - _wallCouplingClearance;
    if (lastBeforeCoupling >= corner + _wallCouplingClearance) {
      return math.min(target, lastBeforeCoupling);
    }
    // A short outlet can use the first following straight with enough room.
    var start = end;
    for (var next = index + 1; next < _runSequence.length; next++) {
      final straight = _runSequence[next];
      if (straight.type != RunSegmentType.straight) break;
      final finish = start + straight.supportLength;
      final first = start + _wallCouplingClearance;
      final last = math.min(start + RunSegment.stockStickLength, finish) -
          _wallCouplingClearance;
      if (first <= last) return target.clamp(first, last).toDouble();
      start = finish;
    }
    return null;
  }

  void recalculateSupports() {
    // 1. Capture manual entries or box/wall starting points
    final List<Map<String, dynamic>> manualSupports = [];
    if (_hasAuthoredSupports) {
      for (final pos in _supportPositions) {
        manualSupports.add({'pos': pos, 'label': _supportLabels[pos]});
      }
    }
    _supportLabels.forEach((pos, label) {
      final l = label.toLowerCase();
      // Keep manual entries (no pipes), box/wall starts, or anything specifically marked "from box"
      if (!_hasAuthoredSupports && (!label.contains(' | ') ||
          l.contains('from box') ||
          l.contains('off wall'))) {
        manualSupports.add({'pos': pos, 'label': label});
      }
    });

    _supportPositions.clear();
    _supportLabels.clear();

    // 2. Restore them
    for (var s in manualSupports) {
      addSupport(s['pos'], label: s['label']);
    }

    double currentPos = 0.0;
    var onWall = false;
    for (int i = 0; i < _runSequence.length; i++) {
      final seg = _runSequence[i];
      final double start = currentPos;
      final double end = start + seg.supportLength;
      final wallStraight = onWall && seg.type == RunSegmentType.straight;
      final wallTurn = onWall && seg.has90Corner && !seg.isKick90 &&
          (seg.direction == 'up' || seg.direction == 'down');
      onWall = wallStraight || wallTurn || seg.isWallPlaneKick;

      // Keep the user's chosen positions; populate only newly added stages.
      if (_hasAuthoredSupports && !_authoredSupportStages.add(seg.id)) {
        currentPos = end;
        continue;
      }

      if (seg.type == RunSegmentType.straight) {
        // DEFAULT STAGE 1 LOGIC: 3ft and 7ft supports if no manual box supports exist
        if (i == 0) {
          bool hasStartSup = manualSupports.any((s) => s['pos'] < 40.0);
          if (!hasStartSup && seg.length >= 36.0) {
            addSupport(36.0, label: 'Support (from Box) | 36" | 36" from box');
            if (seg.length >= 84.0) {
              addSupport(84.0, label: 'Support | 84" | 84" from box');
            }
          }
        }

        // Find where to start placing supports for this segment.
        double lastSup = _supportPositions.lastWhereOrNull((pos) => pos <= end) ?? 0;
        double next = lastSup + 120.0;

        while (next <= end) {
          if (next > start || (wallStraight &&
              next >= start - _wallCouplingClearance)) {
            // Keep automatically placed supports clear of stock joins and
            // piece ends. A user can still position a support manually.
            final separation = wallStraight ? _wallCouplingClearance : 2.0;
            final fromStart = next - start;
            final stockJoint = start +
                (fromStart / RunSegment.stockStickLength).round() *
                    RunSegment.stockStickLength;
            final nearJoint = stockJoint <= end &&
                (next - stockJoint).abs() < separation;
            final station = nearJoint && !(wallStraight && stockJoint == start)
                ? stockJoint - separation
                : math.min(
                    wallStraight ? math.max(next, start + separation) : next,
                    end - separation,
                  );
            if (station > math.max(start, lastSup) &&
                (!wallStraight || station >= start + separation)) {
              addSupport(station,
                  label: 'Support | ${inchFmt(station - lastSup)}');
              lastSup = station;
              next = station;
            }
          }
          next += 120.0;
        }
      } else if (seg.type == RunSegmentType.bend) {
        if (seg.has90Corner) {
          if (!seg.isBoxTransition) {
            final corner = start + seg.distanceBefore90!;

            // IN Side: 24" back from back of 90
            final targetBefore = corner - seg.inSupportOffset;
            final before = wallTurn
                ? math.max(targetBefore, start + _wallCouplingClearance)
                : targetBefore;
            if (targetBefore > start + 1.0 && before < corner &&
                !_incomingSupportIsOnWallKick(seg)) {
              double gap = before - start;
              addSupport(before,
                  label:
                      'Support (Before Turn) | ${inchFmt(corner - before)} | ${inchFmt(gap)} from last coupling');
            }

            // OUT Side: 24" past back of 90
            final after = seg.isWallPlaneKick
                ? _wallKickOutletSupportStation(i, corner, end)
                : corner + seg.outSupportOffset;
            final endsAtPanel = (seg.direction == 'down' || seg.direction == 'up') &&
                seg.savedResult?.settings.containsKey('panelEntryAboveFloor') == true;
            if (after != null && (seg.isWallPlaneKick || after < end ||
                (!endsAtPanel && after == end))) {
              addSupport(after,
                  label:
                      'Support (After Turn) | ${inchFmt(after - corner)} | from back of 90');
            }
            if (endsAtPanel && end > corner && !_supportPositions.any((position) =>
                    position > corner && position < end && end - position <= 36)) {
              var station = math.max(end - 36, corner + (end - corner) * .75);
              var joint = end;
              for (final cut in seg.savedResult!.panelStraightCuts.reversed) {
                joint -= cut;
                if ((joint - station).abs() < _wallCouplingClearance) {
                  final pastJoint = joint + _wallCouplingClearance;
                  if (pastJoint < end) station = pastJoint;
                }
              }
              addSupport(station,
                  label: 'Support (Panel) | ${inchFmt(end - station)} | ${inchFmt(end - station)} from box / panel');
            }
          }
        }
      }
      currentPos = end;
    }
    notifyListeners();
  }

  void _autoUpdateSupports() {
    // Disabled auto-population to give user full control.
    // Supports will only be added via the Proactive Planner or manual Hub entries.
  }

  double get totalRunLength =>
      _runSequence.fold(0.0, (sum, seg) => sum + seg.length);

  /// Cuts share compatible stock, but remain separate installed pieces. Joins
  /// follow physical paths, independently of how those pieces are cut from stock.
  MaterialSummary get projectMaterialSummary => materialsForRacks([this]);

  static String _stockKey(String type, String size) => '$type|${parseInches(size)}';

  static MaterialSummary materialsForRacks(Iterable<RackState> racks) {
    final sources = racks.toList();
    final knownKeys = <Object, String>{};
    // Legacy straight stages have no frozen stock metadata. Recover their
    // material from matching path identities, never from a different pipe index.
    for (final rack in sources) {
      for (final pipe in rack.allConduits) {
        knownKeys[pipe.id] = _stockKey(pipe.conduitType.name, pipe.size);
      }
      for (final stage in rack.runSequence) {
        for (var i = 0; i < stage.multiplier; i++) {
          final pipes = stage.savedResult?.pipes;
          if (stage.stockKeys != null) {
            knownKeys[stage.pipePathAt(i)] = stage.stockKeys![i];
          } else if (pipes != null && i < pipes.length) {
            knownKeys[stage.pipePathAt(i)] = _stockKey(pipes[i].conduitType, pipes[i].size);
          }
        }
      }
    }
    final pool = _StockCutPool();
    final counted = <Object>{};
    int totalCouplings = 0;
    int totalFittings = 0;
    for (final rack in sources) {
      final activePaths = <Object>{};
      for (final seg in rack.runSequence) {
        final firstVisit = counted.add(seg.id);
        if (seg.type == RunSegmentType.fitting) {
          if (firstVisit) totalFittings++;
          activePaths.clear();
          continue;
        }
        final paths = List<Object>.generate(seg.multiplier, seg.pipePathAt);
        activePaths.removeWhere((id) => !paths.contains(id));
        for (int i = 0; i < seg.multiplier; i++) {
          final sticks = seg.stockStickCountAt(i);
          if (sticks == 0) continue;
          if (firstVisit) {
            totalCouplings += sticks - 1;
            if (activePaths.contains(paths[i])) totalCouplings++;
            final pipes = seg.savedResult?.pipes;
            final savedPipe = pipes != null && i < pipes.length ? pipes[i] : null;
            final Object key = savedPipe != null
                ? _stockKey(savedPipe.conduitType, savedPipe.size)
                : seg.stockKeys?[i] ?? knownKeys[paths[i]] ?? (seg.id, i);
            pool.add(key, savedPipe?.markC ?? seg.length - seg.riserLength);
            for (final cut in seg.riserCuts) { pool.add(key, cut); }
            for (final cut in seg.savedResult?.panelStraightCuts ?? <double>[]) {
              pool.add(key, cut);
            }
          }
          activePaths.add(paths[i]);
        }
      }
    }
    final totalSticks = pool.sticks;
    return MaterialSummary(
      sticks: totalSticks,
      couplings: totalCouplings,
      fittings: totalFittings,
      footage: totalSticks * 10.0,
      cutFootage: pool.inches / 12,
    );
  }
  double get totalRunDegrees {
    double total = 0;
    for (var seg in _runSequence.reversed) {
      if (seg.type == RunSegmentType.fitting) break; // Pull points reset count
      total += seg.degrees;
    }
    return total;
  }

  void setFullStick(bool val) {
    _isFullStick = val;
    _recalculate();
    notifyListeners();
  }

  double get actualFinishDistance {
    final shrink = _shrink(offsetHeight, bendAngle);
    return 120.0 - shrink;
  }

  void clearRunSequence() {
    _parallel90IncomingWallKick = null;
    if (_sharedStageIds.isNotEmpty) {
      _runSequence.removeWhere((stage) => !isSharedStage(stage.id));
      _supportPositions.removeWhere((pos) => !isSharedSupport(pos));
      _supportLabels.removeWhere((pos, _) => !isSharedSupport(pos));
      _committedBendIds.clear();
      notifyListeners();
      return;
    }
    _committedBendIds.clear();
    _hasAuthoredSupports = false;
    _authoredSupportStages.clear();
    _runSequence.clear();
    _supportPositions.clear();
    _supportLabels.clear();
    notifyListeners();
  }

  void setCalcMode(RackCalcMode mode) {
    if (_calcMode != mode) {
      for (final pipe in _allConduits) {
        pipe.allowances = const RigidConduitAllowances();
        pipe.allowanceNeedsReview = false;
      }
    }
    _calcMode = mode;
    _recalculate();
    notifyListeners();
  }

  void select(int index) {
    if (index >= 0 && index < _allConduits.length) {
      _selectedPipeIndex = index;
      notifyListeners();
    }
  }

  void setSpacing(double val) {
    centerToCenterSpacing = val;
    _recalculate();
    notifyListeners();
  }

  void setBoxSpacing(double val) {
    boxSpacing = val;
    _recalculate();
    notifyListeners();
  }

  void setRackBenderBrand(String? brand) {
    benderBrand = brand;
    _recalculate();
    notifyListeners();
  }

  void setParallel90BenderData(
      {required double gain,
      required double takeup,
      double? clr,
      double? pipeOD,
      String? brand}) {
    benderGain = gain;
    benderTakeup = takeup;
    if (clr != null) kickCLR = clr;
    if (pipeOD != null) kickPipeOD = pipeOD;

    // Also apply to current conduit for persistent individual results
    if (_selectedPipeIndex >= 0 && _selectedPipeIndex < _allConduits.length) {
      final p = _allConduits[_selectedPipeIndex];
      if (brand != null) p.benderBrand = brand;
      p.benderGain = gain;
      p.benderTakeup = takeup;
      if (clr != null) p.benderCLR = clr;
      if (pipeOD != null) p.pipeOD = pipeOD;
    }

    _recalculate();
    notifyListeners();
  }

  void setStubLength(double val) {
    parallel90Stub = val;
    _recalculate();
    notifyListeners();
  }

  void setLegLength(double val) {
    parallel90Leg = val;
    _recalculate();
    notifyListeners();
  }

  void setPipeODs(Map<int, double> ods) {
    _pipeODs = ods;
    notifyListeners();
  }

  void setConduitType(String typeStr) {
    final type = typeStr == 'RMC' || typeStr == 'Rigid'
        ? BoxLayoutConduitType.grc
        : BoxLayoutConduitType.emt;
    var changed = false;
    for (final (index, pipe) in _allConduits.indexed) {
      if (pipe.conduitType == type) continue;
      if (!changed) _pipeODs = Map.of(_pipeODs);
      changed = true;
      _clearPipeBender(pipe);
      pipe.allowances = const RigidConduitAllowances();
      pipe.allowanceNeedsReview = false;
      pipe.conduitType = type;
      final diameters = type == BoxLayoutConduitType.grc
          ? bending_data.grcOD : bending_data.emtOD;
      pipe.pipeOD = diameters[_pipeSizeKey(pipe.size)];
      if (pipe.pipeOD case final diameter?) _pipeODs[index] = diameter;
    }
    if (changed) {
      benderBrand = null;
      benderGain = 0;
      benderTakeup = 0;
      kickCLR = 0;
      kickPipeOD = _allConduits.firstOrNull?.pipeOD ?? 0;
    }
    _recalculate();
    notifyListeners();
  }

  void _clearPipeBender(ConduitData pipe) {
    pipe.benderBrand = null;
    pipe.benderTakeup = null;
    pipe.benderGain = null;
    pipe.benderCLR = null;
    pipe.benderOverridden = false;
  }

  /// Reset the assigned size group, including pipes that are not selected.
  /// Historical stage results retain their captured bender measurements.
  void clearBenderForSize(String size, bending_data.ConduitType type) {
    for (final pipe in _allConduits) {
      final pipeType = pipe.conduitType == BoxLayoutConduitType.grc
          ? bending_data.ConduitType.rigid : bending_data.ConduitType.emt;
      if (_pipeSizeKey(pipe.size) == _pipeSizeKey(size) && pipeType == type) {
        _clearPipeBender(pipe);
      }
    }
    benderBrand = null;
    benderGain = 0;
    benderTakeup = 0;
    kickCLR = 0;
    _recalculate();
    notifyListeners();
  }

  List<String>? _stagePipeIds(int count) => _allConduits.length >= count
      ? _allConduits.take(count).map((pipe) => pipe.id).toList() : null;

  List<String> _stageStockKeys(int count) => List.generate(count, (i) {
    final pipe = i < _allConduits.length ? _allConduits[i] : _allConduits.first;
    return _stockKey(pipe.conduitType.name, pipe.size);
  });

  /// Retain selected pipe identities and bender overrides. History stays frozen.
  void changeContinuingPipes(List<int?> sources, List<String> sizes) {
    if (sources.isEmpty || sources.length != sizes.length ||
        sources.whereType<int>().toSet().length != sources.whereType<int>().length ||
        sources.whereType<int>().any((i) => i < 0 || i >= _allConduits.length)) {
      throw ArgumentError('Select valid, distinct continuing pipes.');
    }
    final type = _allConduits.isEmpty ? BoxLayoutConduitType.emt : _allConduits.first.conduitType;
    final next = <ConduitData>[];
    for (int i = 0; i < sources.length; i++) {
      final source = sources[i];
      final size = sizes[i].replaceAll('"', '').trim();
      final old = source == null ? null : _allConduits[source];
      next.add(old != null && old.size.replaceAll('"', '').trim() == size
          ? old : ConduitData(size: size, conduitType: type));
    }
    _allConduits..clear()..addAll(next);
    _selectedPipeIndex = 0;
    // The caller supplies new spacing immediately afterwards.
  }

  /// Rack setup assigns a bender to a size group, not just the selected pipe.
  void assignBenderToSize(bending_data.Bender bender) {
    for (final pipe in _allConduits) {
      final type = pipe.conduitType == BoxLayoutConduitType.grc
          ? bending_data.ConduitType.rigid : bending_data.ConduitType.emt;
      if (_pipeSizeKey(pipe.size) != bender.conduitSize || type != bender.conduitType) continue;
      pipe.benderBrand = bender.brand;
      pipe.benderTakeup = bender.deduct;
      pipe.benderGain = bender.gain;
      pipe.benderCLR = bender.clr;
      pipe.benderOverridden = true;
    }
    _recalculate();
    notifyListeners();
  }

  void setPipeProgressionOffsets(List<double> offsets, {List<String>? sizes}) {
    _pipeProgressionOffsets = offsets;
    final type = _allConduits.isNotEmpty
        ? _allConduits.first.conduitType
        : BoxLayoutConduitType.emt;

    // Remove extra conduits
    if (_allConduits.length > offsets.length) {
      _allConduits.removeRange(offsets.length, _allConduits.length);
    }

    // Update existing or add new ones
    for (var i = 0; i < offsets.length; i++) {
      String sizeStr = '0.5';
      if (sizes != null && i < sizes.length) {
        sizeStr = sizes[i].replaceAll('"', '').trim();
      }

      if (i < _allConduits.length) {
        // KEEP EXISTING DATA if size/type hasn't changed drastically
        if (_pipeSizeKey(_allConduits[i].size) != _pipeSizeKey(sizeStr)) {
          _allConduits[i].allowances = const RigidConduitAllowances();
          _allConduits[i].allowanceNeedsReview = false;
          _allConduits[i].benderBrand = null;
          _allConduits[i].benderTakeup = null;
          _allConduits[i].benderGain = null;
          _allConduits[i].benderCLR = null;
          _allConduits[i].benderOverridden = false;
        }
        _allConduits[i].size = sizeStr;
        _allConduits[i].conduitType = type;
      } else {
        // ADD NEW
        _allConduits.add(ConduitData(size: sizeStr, conduitType: type));
      }
    }

    // Guard: Ensure we always have at least one conduit
    if (_allConduits.isEmpty) {
      _allConduits.add(ConduitData(size: '0.5', conduitType: type));
    }

    _selectedPipeIndex = _selectedPipeIndex.clamp(0, _allConduits.length - 1);

    _recalculate();
    notifyListeners();
  }

  void initializeFromBoxLayout({
    required List<String> pipeSizes,
    required double spacing,
    required bool isCenterToCenter,
    required String conduitType,
  }) {
    _isFromBox = true;
    _allConduits.clear();
    final type = conduitType == 'RMC'
        ? BoxLayoutConduitType.grc
        : BoxLayoutConduitType.emt;
    for (var size in pipeSizes) {
      _allConduits.add(ConduitData(size: size, conduitType: type));
    }

    // Guard: Ensure we always have at least one conduit to prevent RangeErrors
    if (_allConduits.isEmpty) {
      _allConduits.add(ConduitData(size: '0.5', conduitType: type));
    }

    _selectedPipeIndex = 0;
    centerToCenterSpacing = spacing;
    _recalculate();
    notifyListeners();
  }

  void resetParallel90sState() {
    _parallel90IncomingWallKick = null;
    parallel90Stub = 0;
    parallel90Leg = 0;
    _recalculate();
    notifyListeners();
  }

  void setMeasureToTop(bool val) {
    _measureToTop = val;
    _recalculate();
    notifyListeners();
  }

  void setSupportDepth(double val) {
    _supportDepth = val;
    _recalculate();
    notifyListeners();
  }

  void setDistanceFromWall(double val) {
    _distanceFromWall = val;
    _recalculate();
    notifyListeners();
  }

  void setDistanceFromBox(double val) {
    _distanceFromBox = val;
    _recalculate();
    notifyListeners();
  }

  void setParallel90Direction(String dir) {
    _parallel90Direction = dir;
    _recalculate();
    notifyListeners();
  }

  void startOffsetUp() {
    _calcMode = RackCalcMode.offset;
    _offsetDirectionSign = 0;
    _recalculate();
    notifyListeners();
  }

  void startOffsetLeft() {
    _calcMode = RackCalcMode.parallelOffset;
    _offsetDirectionSign = -1;
    _recalculate();
    notifyListeners();
  }

  void startOffsetRight() {
    _calcMode = RackCalcMode.parallelOffset;
    _offsetDirectionSign = 1;
    _recalculate();
    notifyListeners();
  }

  void startOffsetDown() {
    _calcMode = RackCalcMode.parallelOffset;
    _offsetDirectionSign = 2; // Use 2 for Down
    _recalculate();
    notifyListeners();
  }

  void startRollingOffset() {
    _calcMode = RackCalcMode.rollingOffset;
    _recalculate();
    notifyListeners();
  }

  /// Changes the visual/rack direction without changing the selected bend
  /// mode. This is important for Rolling Offset, where the ordinary
  /// `startOffset...` helpers would otherwise switch the calculation back to
  /// Standard Offset.
  void setOffsetDirection(int directionSign) {
    if (directionSign != -1 &&
        directionSign != 0 &&
        directionSign != 1 &&
        directionSign != 2) {
      throw ArgumentError.value(
        directionSign,
        'directionSign',
        'Expected -1 (left), 0 (up), 1 (right), or 2 (down).',
      );
    }
    _offsetDirectionSign = directionSign;
    _recalculate();
    notifyListeners();
  }

  void setKick90RackStyle(Kick90RackStyle style) {
    _kick90RackStyle = style;
    _recalculate();
    notifyListeners();
  }

  void setBendingMethod(bending_data.BendingMethod method,
      {bool? arrow, bool? reverse}) {
    bendingMethod = method;
    if (arrow != null) isArrowMethod = arrow;
    if (reverse != null) isBenderDirectionReversed = reverse;
    _recalculate();
    notifyListeners();
  }

  void setKick90Inputs({
    required double stub,
    required double height,
    required double angle,
    required double leg,
    required double matchBendDistance,
    required double gain,
    required double takeup,
    required double clr,
    required double pipeOD,
    required bending_data.BendingMethod method,
    required Kick90RackStyle style,
    String? size,
  }) {
    kickStubLength = stub;
    kickHeight = height;
    kickAngle = angle;
    kickLegLength = leg;
    kickMatchBendDistance = matchBendDistance;
    benderGain = gain;
    benderTakeup = takeup;
    kickCLR = clr;
    kickPipeOD = pipeOD;
    if (size != null) kickSize = size;
    bendingMethod = method;
    _kick90RackStyle = style;

    _recalculate();
    notifyListeners();
  }

  void setOffsetInputs({
    required double distanceToObstruction,
    required double offsetHeightValue,
    required double overallLengthValue,
    double? bendAngleValue,
    bending_data.OffsetLayoutDirection? layoutDirection,
  }) {
    offsetDistance = distanceToObstruction;
    offsetHeight = offsetHeightValue;
    overallLength = overallLengthValue;
    if (bendAngleValue != null) bendAngle = bendAngleValue;
    if (layoutDirection != null) offsetLayoutDirection = layoutDirection;

    _recalculate();
    notifyListeners();
  }

  void setRollingOffsetInputs({
    required double distanceToObstruction,
    required double verticalOffset,
    required double horizontalOffset,
    required double overallLengthValue,
    double? bendAngleValue,
    bending_data.OffsetLayoutDirection? layoutDirection,
  }) {
    offsetDistance = distanceToObstruction;
    offsetHeight = verticalOffset;
    offsetHorizontal = horizontalOffset;
    overallLength = overallLengthValue;
    if (bendAngleValue != null) bendAngle = bendAngleValue;
    if (layoutDirection != null) offsetLayoutDirection = layoutDirection;

    _recalculate();
    notifyListeners();
  }

  double get totalBoxSpread {
    if (_allConduits.isEmpty) return 0.0;
    final centers = boxCenterMarks;
    if (centers.isEmpty) return 0.0;

    final double firstRad = _pipeODs[0] != null ? _pipeODs[0]! / 2 : 0.0;
    final double lastRad = _pipeODs[_allConduits.length - 1] != null
        ? _pipeODs[_allConduits.length - 1]! / 2
        : 0.0;

    return centers.last - centers.first + firstRad + lastRad;
  }

  List<double> get boxCenterMarks {
    if (_allConduits.isEmpty) return [];

    List<double> centers = [];
    double multiplier = 1.0;

    if (_calcMode == RackCalcMode.kick90 &&
        _kick90RackStyle == Kick90RackStyle.parallel) {
      multiplier = bending_data.calculateCosecant(kickAngle);
    }

    for (int i = 0; i < _allConduits.length; i++) {
      final double runOffset =
          i < _pipeProgressionOffsets.length ? _pipeProgressionOffsets[i] : 0.0;
      centers.add(runOffset * multiplier);
    }

    return centers;
  }

  void forceRefresh() {
    _recalculate();
    notifyListeners();
  }

  void _recalculate() {
    // 1. Sync bender data for each conduit if a brand is selected
    final type = _allConduits.isNotEmpty
        ? _allConduits.first.conduitType
        : BoxLayoutConduitType.emt;
    final bendingType = type == BoxLayoutConduitType.grc
        ? bending_data.ConduitType.rigid
        : bending_data.ConduitType.emt;

    for (var pipe in _allConduits) {
      if (pipe.benderOverridden) continue;

      final activeBrand = pipe.benderBrand ?? benderBrand;
      if (activeBrand != null) {
        final match = bending_data.benderDatabase.firstWhereOrNull((b) =>
            b.brand == activeBrand &&
            b.conduitSize == _pipeSizeKey(pipe.size) &&
            b.conduitType == bendingType);
        if (match != null) {
          pipe.benderGain = match.gain;
          pipe.benderTakeup = match.deduct;
          pipe.benderCLR = match.clr;

          final numericalSize = _pipeSizeKey(pipe.size);
          pipe.pipeOD = bendingType == bending_data.ConduitType.rigid
              ? bending_data.grcOD[numericalSize]
              : bending_data.emtOD[numericalSize];
        }
      }
    }

    switch (_calcMode) {
      case RackCalcMode.kick90:
        _calculateKick90Rack();
        break;
      case RackCalcMode.parallel90:
        _calculateParallel90s();
        break;
      case RackCalcMode.offset:
      case RackCalcMode.parallelOffset:
        _calculateOffsetRack();
        break;
      case RackCalcMode.rollingOffset:
      case RackCalcMode.parallelRollingOffset:
        _calculateRollingOffsetRack();
        break;
    }
    _applyRigidAllowances();
  }

  bool canAdjustRigidPipe(ConduitData pipe) =>
      pipe.conduitType == BoxLayoutConduitType.grc &&
      pipe.ol > 0 && pipe.ol <= RunSegment.stockStickLength + 1e-8 &&
      !(_calcMode == RackCalcMode.parallel90 && (_isFromBox ||
          _parallel90Direction == 'up' || _parallel90Direction == 'down')) &&
      !(_calcMode != RackCalcMode.kick90 && _calcMode != RackCalcMode.parallel90 && _isFullStick);

  bool _allowancesFit(ConduitData p, RigidConduitAllowances value, {
    required double markA, required double markB, required double cut,
  }) {
    final takeup = p.benderTakeup ?? benderTakeup;
    final radius = p.benderCLR ?? kickCLR;
    final od = p.pipeOD ?? kickPipeOD;
    if (radius <= 0 || od <= 0 || value.adjustCut(cut) > RunSegment.stockStickLength + 1e-8) return false;
    final double curveStart;
    final double curveEnd;
    if (_calcMode == RackCalcMode.parallel90) {
      curveStart = markA + takeup - radius - od / 2;
      curveEnd = curveStart + math.pi * radius / 2;
    } else if (_calcMode == RackCalcMode.kick90) {
      final referenceTakeup = _kick90RackStyle == Kick90RackStyle.perpendicular
          ? (_allConduits.first.benderTakeup ?? benderTakeup) : takeup;
      final referenceShift = bending_data.convertCenterMarkToBenderReference(
          centerMark: 0, method: bendingMethod, clr: kickCLR, deduct: referenceTakeup,
          pipeOD: kickPipeOD, angleDeg: p.angle,
          reverse: _kick90RackStyle == Kick90RackStyle.sameAngle && isBenderDirectionReversed);
      curveStart = markA + takeup - radius - od / 2;
      curveEnd = markB - referenceShift + math.pi * radius * p.angle / 360;
    } else {
      final centerShift = isArrowMethod
          ? (offsetLayoutDirection == bending_data.OffsetLayoutDirection.towardObstruction ? -1 : 1) *
              bending_data.calculateRadiusAdjustment(clr: radius, angleDeg: p.angle)
          : -bending_data.convertCenterMarkToBenderReference(centerMark: 0,
              method: bendingMethod, clr: radius, deduct: takeup, pipeOD: od,
              angleDeg: p.angle, reverse: isBenderDirectionReversed);
      final halfArc = math.pi * radius * p.angle / 360;
      curveStart = math.min(markA, markB) + centerShift - halfArc;
      curveEnd = math.max(markA, markB) + centerShift + halfArc;
    }
    return value.fits(markA: markA, markB: _calcMode == RackCalcMode.parallel90 ? markA : markB,
      cut: cut, centerA: curveStart, centerB: curveEnd);
  }

  bool rigidAllowancesFit(ConduitData pipe, RigidConduitAllowances value) =>
      canAdjustRigidPipe(pipe) && _allowancesFit(pipe, value,
        markA: pipe.markA - pipe.allowances.start,
        markB: _calcMode == RackCalcMode.parallel90 ? 0 : pipe.markB - pipe.allowances.start,
        cut: pipe.ol - pipe.allowances.start - pipe.allowances.end);

  bool setRigidAllowances(ConduitData pipe, RigidConduitAllowances value) {
    if (!_allConduits.contains(pipe) || !canAdjustRigidPipe(pipe) ||
        (value.isAdjusted && !rigidAllowancesFit(pipe, value))) return false;
    pipe.allowances = value;
    pipe.allowanceNeedsReview = false;
    _recalculate();
    notifyListeners();
    return true;
  }

  void clearRigidAllowances() {
    if (!_allConduits.any((pipe) => pipe.allowances.isAdjusted || pipe.allowanceNeedsReview)) return;
    for (final pipe in _allConduits) {
      pipe.allowances = const RigidConduitAllowances();
      pipe.allowanceNeedsReview = false;
    }
    _recalculate();
    notifyListeners();
  }

  void _applyRigidAllowances() {
    for (final pipe in _allConduits) {
      final value = pipe.allowances;
      if (!value.isAdjusted) continue;
      if (!canAdjustRigidPipe(pipe) || !_allowancesFit(pipe, value,
          markA: pipe.markA, markB: pipe.markB, cut: pipe.ol)) {
        pipe.allowances = const RigidConduitAllowances();
        pipe.allowanceNeedsReview = true;
        continue;
      }
      pipe.markA += value.start;
      if (_calcMode != RackCalcMode.parallel90) pipe.markB += value.start;
      pipe.ol = value.adjustCut(pipe.ol);
    }
  }

  void _calculateKick90Rack() {
    if (_allConduits.isEmpty) return;

    final double baseToStrut = _isFromBox ? _distanceFromBox : 0.0;

    for (int i = 0; i < _allConduits.length; i++) {
      final pipe = _allConduits[i];
      final spacingOffset =
          i < _pipeProgressionOffsets.length ? _pipeProgressionOffsets[i] : 0.0;

      final double g = pipe.benderGain ?? benderGain;
      final double t = pipe.benderTakeup ?? benderTakeup;

      if (_kick90RackStyle == Kick90RackStyle.parallel) {
        final pipeKickHeight = kickHeight + spacingOffset;
        final boxOffset =
            spacingOffset * bending_data.calculateCosecant(kickAngle);
        final adjustedLeg = kickLegLength + boxOffset;

        final double totalStub = baseToStrut + kickStubLength;

        // Kick 90 layouts always begin at the stub end. Keep A, B, and C in
        // that fixed order even when the entered stub is longer than the leg.
        pipe.markA = bending_data.calculateKick90MarkA(
          stub: totalStub,
          takeUp: t,
        );
        pipe.measureFromTail = true;

        pipe.markB = bending_data.calculateKick90MarkB(
          stub: totalStub,
          kickHeight: pipeKickHeight,
          angleDeg: kickAngle,
          gain90: g,
          pipeOD: kickPipeOD,
          clr: kickCLR,
          deduct: t,
          method: bendingMethod,
        );

        pipe.ol = bending_data.calculateKick90CutLength(
          stub: totalStub,
          leg: adjustedLeg,
          kickHeight: pipeKickHeight,
          angleDeg: kickAngle,
          gain90: g,
        );

        pipe.angle = kickAngle;
      } else if (_kick90RackStyle == Kick90RackStyle.perpendicular) {
        final firstPipe = _allConduits.first;
        final double totalStub = baseToStrut + kickStubLength;

        if (i == 0) {
          pipe.markA = bending_data.calculateKick90MarkA(
            stub: totalStub,
            takeUp: t,
          );
          pipe.measureFromTail = true;

          pipe.markB = bending_data.calculateKick90MarkB(
            stub: totalStub,
            kickHeight: kickHeight,
            angleDeg: kickAngle,
            gain90: g,
            pipeOD: kickPipeOD,
            clr: kickCLR,
            deduct: t,
            method: bendingMethod,
          );

          pipe.ol = bending_data.calculateKick90CutLength(
            stub: totalStub,
            leg: kickLegLength,
            kickHeight: kickHeight,
            angleDeg: kickAngle,
            gain90: g,
          );

          pipe.angle = kickAngle;
          pipe.measureFromTail = true;
        } else {
          pipe.markA = firstPipe.markA;
          pipe.markB = bending_data.calculateKick90ForwardMarkB(
            baseMarkB: firstPipe.markB,
            // All Forward directions number from the inside pipe outward.
            spacingOffset: spacingOffset,
            angleDeg: kickAngle,
          );
          pipe.ol = firstPipe.ol;
          pipe.angle = firstPipe.angle;
          pipe.measureFromTail = true;
        }
      } else if (_kick90RackStyle == Kick90RackStyle.sameAngle) {
        final result = bending_data.calculateKick90SameAnglePlaneChange(
          pipeIndex: i,
          baseStub: baseToStrut + kickStubLength,
          baseKickHeight: kickHeight,
          spacingOffset: spacingOffset,
          angleDeg: kickAngle,
          leg: kickLegLength,
          takeUp: t,
          gain90: g,
          pipeOD: kickPipeOD,
          clr: kickCLR,
          method: bendingMethod,
          reverse: isBenderDirectionReversed,
        );
        pipe.markA = result.markA;
        pipe.markB = result.markB;
        pipe.ol = result.markC;
        pipe.angle = result.angleDeg;
        pipe.measureFromTail = true;
      } else if (_kick90RackStyle == Kick90RackStyle.sameStart) {
        final result = bending_data.calculateKick90SameStartPlaneChange(
          pipeIndex: i,
          baseStub: baseToStrut + kickStubLength,
          baseKickHeight: kickHeight,
          spacingOffset: spacingOffset,
          sameStartRun: kickMatchBendDistance,
          leg: kickLegLength,
          takeUp: t,
          gain90: g,
          pipeOD: kickPipeOD,
        );

        pipe.markA = result.markA;
        pipe.markB = bending_data.calculateKick90MarkBFromDistanceBetweenBends(
          stub: result.stub,
          distanceBetweenBends: result.distanceBetweenBends,
          angleDeg: result.angleDeg,
          gain90: g,
          pipeOD: kickPipeOD,
          clr: kickCLR,
          deduct: t,
          method: bendingMethod,
        );
        pipe.ol = result.markC;
        pipe.angle = result.angleDeg;
        pipe.measureFromTail = true;
      } else if (_kick90RackStyle == Kick90RackStyle.sameAngleSamePlane) {
        final result = bending_data.calculateKick90SameAngleSamePlane(
          pipeIndex: i,
          baseStub: baseToStrut + kickStubLength,
          baseLeg: kickLegLength,
          kickHeight: kickHeight,
          spacingOffset: spacingOffset,
          angleDeg: kickAngle,
          takeUp: t,
          gain90: g,
          pipeOD: kickPipeOD,
          clr: kickCLR,
          method: bendingMethod,
        );
        pipe.markA = result.markA;
        pipe.markB = result.markB;
        pipe.ol = result.markC;
        pipe.angle = result.angleDeg;
        pipe.measureFromTail = true;
      } else if (_kick90RackStyle == Kick90RackStyle.sameStartSamePlane) {
        final result = bending_data.calculateKick90SameStartSamePlane(
          pipeIndex: i,
          baseStub: baseToStrut + kickStubLength,
          baseLeg: kickLegLength,
          kickHeight: kickHeight,
          baseMatchBendDistance: kickMatchBendDistance,
          spacingOffset: spacingOffset,
          takeUp: t,
          gain90: g,
          pipeOD: kickPipeOD,
          clr: kickCLR,
          method: bendingMethod,
        );
        pipe.markA = result.markA;
        pipe.markB = result.markB;
        pipe.ol = result.markC;
        pipe.angle = result.angleDeg;
        pipe.measureFromTail = true;
      }
    }
  }

  String? get benderFitWarning => benderFitWarningFor();

  /// One problem/action per condition, regardless of how many pipes share it.
  /// Detailed per-pipe findings remain available for eligibility and saved data.
  String? get kickFitWarningSummary {
    if (_calcMode != RackCalcMode.kick90) return null;
    final findings = [for (final pipe in _allConduits) ...kickBenderFitFindingsFor(pipe)];
    final codes = findings.map((f) => f.code).toSet();
    final messages = <String>[];
    if (codes.contains('curveOverlap')) {
      messages.add('The kick is too close to the 90. Try another angle to move the bends farther apart.');
    }
    if (codes.contains('curveOutsidePiece')) {
      messages.add('The kick does not fit on the cut piece. Increase ‘Leg Length’ or try another angle. '
        'Pipe added beyond a coupling does not provide bending room.');
    } else if (codes.contains('shortKickTail')) {
      final tails = findings.where((f) => f.code == 'shortKickTail')
          .map((f) => f.available).whereType<double>();
      final shortest = tails.reduce(math.min);
      messages.add('The shortest leg after the kick is ${inchFmt(shortest)}, below the app’s 12″ planning margin. '
        'Increase ‘Leg Length’ or try another angle, and check bender grip.');
    }
    if (codes.contains('pieceLength')) {
      messages.add('At least one bent piece exceeds a 10-foot stick. Review the stub and leg lengths before bending.');
    }
    // Preserve other distinct failures, including actual manufacturer limits.
    const summarized = {'curveOverlap', 'curveOutsidePiece', 'shortKickTail', 'pieceLength'};
    if (fit.benderFitText(findings.where((f) => !summarized.contains(f.code))) case final other?) {
      messages.add(other);
    }
    if (messages.isEmpty && kickClearanceWarning != null) {
      messages.add('The kick is close to the 90. Check bender clearance before bending.');
    }
    if (messages.isEmpty) return null;
    final text = messages.join('\n');
    return canPreviewKickAngles ? text : text.replaceAll('Try another angle',
      'Review the match-bend distance').replaceAll('or try another angle',
      'or adjust the match-bend distance');
  }

  /// These layouts accept an angle. Match Bend layouts derive their angles
  /// from the entered distance, so changing an angle would have no effect.
  bool get canPreviewKickAngles => _calcMode == RackCalcMode.kick90 &&
      _allConduits.isNotEmpty &&
      _kick90RackStyle != Kick90RackStyle.sameStart &&
      _kick90RackStyle != Kick90RackStyle.sameStartSamePlane;

  /// Calculate on an isolated snapshot: previews never change the live rack,
  /// history, selection, progression or per-pipe bender overrides.
  List<RackKickAngleOption> previewKickAngles({bool maximizeStub = false,
      double? fallbackMinimum}) {
    if (!canPreviewKickAngles) return const [];
    final snapshot = captureResult({});
    return [for (final angle in const [10.0, 15.0, 22.5, 30.0, 45.0, 60.0])
      _previewKickAngle(snapshot, angle, maximizeStub: maximizeStub,
          fallbackMinimum: fallbackMinimum)];
  }

  RackKickAngleOption _previewKickAngle(SavedBendResult snapshot, double angle,
      {required bool maximizeStub, double? fallbackMinimum}) {
    final draft = RackState.fromSavedResult(snapshot)
      .._distanceFromBox = _distanceFromBox
      ..kickCLR = kickCLR
      ..kickPipeOD = kickPipeOD
      ..benderGain = benderGain
      ..benderTakeup = benderTakeup
      ..kickSize = kickSize
      ..kickAngle = angle;
    draft._calculateKick90Rack();
    draft._applyRigidAllowances();
    final findings = <fit.BenderFitFinding>[];
    if (maximizeStub) {
      final maximum = draft.maximumKickStub(fallbackMinimum: fallbackMinimum);
      if (maximum == null) {
        findings.add(const fit.BenderFitFinding('invalid',
            'MAX STUB cannot fit this angle on one stick.'));
      } else {
        draft.kickStubLength = maximum;
        draft._calculateKick90Rack();
        draft._applyRigidAllowances();
      }
    }
    if (![kickStubLength, kickHeight, kickLegLength, kickCLR, kickPipeOD]
            .every((v) => v.isFinite && v > 0)) {
      findings.add(const fit.BenderFitFinding('invalid', 'Check the rack kick dimensions first.'));
    }
    var minimumGap = double.infinity;
    var minimumTail = double.infinity;
    for (var i = 0; i < draft._allConduits.length; i++) {
      final pipe = draft._allConduits[i];
      if (pipe.allowanceNeedsReview) {
        findings.add(fit.BenderFitFinding('invalid',
          'P${i + 1}: The selected rigid allowances do not fit this angle.'));
      }
      final checks = draft.kickBenderFitFindingsFor(pipe);
      for (final finding in checks) {
        findings.add(fit.BenderFitFinding(finding.code,
          'P${i + 1}: ${finding.message}', limit: finding.limit,
          available: finding.available));
      }
      final takeup = pipe.benderTakeup ?? draft.benderTakeup;
      final referenceTakeup = draft._kick90RackStyle == Kick90RackStyle.perpendicular
          ? (draft._allConduits.first.benderTakeup ?? draft.benderTakeup) : takeup;
      final shift = bending_data.convertCenterMarkToBenderReference(
        centerMark: 0, method: draft.bendingMethod, clr: draft.kickCLR,
        deduct: referenceTakeup, pipeOD: draft.kickPipeOD, angleDeg: pipe.angle,
        reverse: draft._kick90RackStyle == Kick90RackStyle.sameAngle &&
            draft.isBenderDirectionReversed);
      final radius = pipe.benderCLR ?? draft.kickCLR;
      final od = pipe.pipeOD ?? draft.kickPipeOD;
      final center = pipe.markB - shift;
      final halfArc = math.pi * radius * pipe.angle / 360;
      minimumGap = math.min(minimumGap, center - halfArc -
          bending_data.calculateCurveEnd(stub: pipe.markA + takeup, clr: radius, pipeOD: od));
      minimumTail = math.min(minimumTail, math.min(pipe.ol, 120) - center - halfArc);
      if (![pipe.markA, pipe.markB, pipe.ol, pipe.angle].every((v) => v.isFinite) ||
          pipe.markA < 0 || pipe.markB < 0 || pipe.ol <= 0) {
        findings.add(fit.BenderFitFinding('invalid', 'P${i + 1}: Check the bend dimensions.'));
      }
    }
    if (draft.kickClearanceWarning case final advisory?) {
      findings.add(fit.BenderFitFinding('kickClearanceAdvisory', advisory));
    }
    final pipes = draft.captureResult({}).pipes;
    final stubLength = draft.kickStubLength;
    draft.dispose();
    return RackKickAngleOption(angle: angle, pipes: pipes, stubLength: stubLength,
      curveGap: minimumGap, straightAfterKick: minimumTail, findings: findings);
  }

  /// The same physical kick check used by the warning text, for one conduit.
  /// Keep the numeric results and their visual warning in agreement.
  List<fit.BenderFitFinding> kickBenderFitFindingsFor(ConduitData p) {
    if (_calcMode != RackCalcMode.kick90 || p.ol <= 0) return const [];
    final takeup = p.benderTakeup ?? benderTakeup;
    final radius = p.benderCLR ?? kickCLR;
    final type = p.conduitType == BoxLayoutConduitType.grc
        ? bending_data.ConduitType.rigid : bending_data.ConduitType.emt;
    final od = (p.pipeOD ?? 0) > 0 ? p.pipeOD!
        : (type == bending_data.ConduitType.rigid ? bending_data.grcOD
            : bending_data.emtOD)[_pipeSizeKey(p.size)] ?? kickPipeOD;
    final reverse = _kick90RackStyle == Kick90RackStyle.sameAngle && isBenderDirectionReversed;
    final referenceTakeup = _kick90RackStyle == Kick90RackStyle.perpendicular
        ? (_allConduits.first.benderTakeup ?? benderTakeup) : takeup;
    final shift = bending_data.convertCenterMarkToBenderReference(
      centerMark: 0, method: bendingMethod, clr: kickCLR,
      deduct: referenceTakeup, pipeOD: kickPipeOD, angleDeg: p.angle, reverse: reverse);
    return fit.checkKickBenderFit(
      bender: bending_data.Bender(brand: p.benderBrand ?? benderBrand ?? 'Custom',
        conduitSize: _pipeSizeKey(p.size), conduitType: type,
        deduct: takeup, clr: radius, gain: p.benderGain ?? benderGain),
      stub: p.markA + takeup, pipeOD: od, angle: p.angle,
      center: p.markB - shift, pieceLength: p.ol);
  }

  String? benderFitWarningFor({double? panelBentDrop}) {
    final messages = <String>[];
    for (var i = 0; i < _allConduits.length; i++) {
      final p = _allConduits[i];
      if (p.ol <= 0) continue;
      final takeup = p.benderTakeup ?? benderTakeup;
      final radius = p.benderCLR ?? kickCLR;
      final diameters = p.conduitType == BoxLayoutConduitType.grc
          ? bending_data.grcOD : bending_data.emtOD;
      final od = (p.pipeOD ?? 0) > 0 ? p.pipeOD!
          : diameters[_pipeSizeKey(p.size)] ?? kickPipeOD;
      final bender = bending_data.Bender(brand: p.benderBrand ?? benderBrand ?? 'Custom',
        conduitSize: _pipeSizeKey(p.size),
        conduitType: p.conduitType == BoxLayoutConduitType.grc
            ? bending_data.ConduitType.rigid : bending_data.ConduitType.emt,
        deduct: takeup, clr: radius, gain: p.benderGain ?? benderGain);
      List<fit.BenderFitFinding> findings;
      if (_calcMode == RackCalcMode.kick90) {
        findings = kickBenderFitFindingsFor(p);
      } else if (_calcMode == RackCalcMode.parallel90) {
        final progression = _parallel90Progression(i);
        final leg = panelBentDrop ?? parallel90Leg;
        final fromTail = panelBentDrop == null ? p.measureFromTail :
            _parallel90FromTail(leg, preferTail: current.measureFromTail);
        findings = fit.check90BenderFit(bender: bender,
          stub: (fromTail ? leg : parallel90Stub) + progression + p.allowances.start,
          otherLeg: (fromTail ? parallel90Stub : leg) + progression + p.allowances.end,
          pipeOD: od, pieceLength: p.ol - (parallel90Leg - leg));
      } else {
        final centerShift = isArrowMethod
            ? (offsetLayoutDirection == bending_data.OffsetLayoutDirection.towardObstruction ? -1 : 1) *
                bending_data.calculateRadiusAdjustment(clr: radius, angleDeg: p.angle)
            : -bending_data.convertCenterMarkToBenderReference(centerMark: 0,
                method: bendingMethod, clr: radius, deduct: takeup, pipeOD: od,
                angleDeg: p.angle, reverse: isBenderDirectionReversed);
        findings = fit.checkOffsetBenderFit(bender: bender,
          height: isRollingMode
              ? math.sqrt(offsetHeight * offsetHeight + offsetHorizontal * offsetHorizontal)
              : offsetHeight,
          angle: p.angle, centers: [p.markA + centerShift, p.markB + centerShift],
          pieceLength: p.ol);
      }
      if (fit.benderFitText(findings) case final message?) {
        messages.add('P${i + 1} (${p.size}): $message');
      }
    }
    return messages.isEmpty ? null : messages.join('\n');
  }

  String? get kickClearanceWarning {
    if (calcMode != RackCalcMode.kick90) return null;
    final affected = <String>[];
    for (var i = 0; i < _allConduits.length; i++) {
      final p = _allConduits[i];
      final takeup = p.benderTakeup ?? benderTakeup;
      final clr = p.benderCLR ?? kickCLR;
      final od = p.pipeOD ?? kickPipeOD;
      final reverse = _kick90RackStyle == Kick90RackStyle.sameAngle && isBenderDirectionReversed;
      // Existing Kick marks use the shared reference CLR/OD. Forward copies
      // the first pipe's mark before adding its progression. Undo that exact
      // reference without changing the accepted marks, then use this pipe's
      // own bender for the physical hook advisory.
      final referenceTakeup = _kick90RackStyle == Kick90RackStyle.perpendicular
          ? (_allConduits.first.benderTakeup ?? benderTakeup) : takeup;
      final referenceShift = bending_data.convertCenterMarkToBenderReference(
          centerMark: 0, method: bendingMethod, clr: kickCLR,
          deduct: referenceTakeup, pipeOD: kickPipeOD,
          angleDeg: p.angle, reverse: reverse);
      final center = p.markB - referenceShift;
      if (bending_data.needsKickClearanceAdvisory(centerMark: center,
          stub: p.markA + takeup, clr: clr, pipeOD: od,
          deduct: takeup, angleDeg: p.angle, reverse: reverse)) {
        affected.add('P${i + 1}');
      }
    }
    return affected.isEmpty ? null
        : '${affected.join(', ')}: ${bending_data.kickClearanceAdvisory}';
  }

  // Use the completed calculation, including actual centers and per-pipe gain.
  // Changing the common leg changes every cut length by the same amount.
  double get parallel90LongestCutLength =>
      _allConduits.map((pipe) => pipe.ol).fold<double>(0, math.max);

  double get parallel90MaxLegLength =>
      parallel90Leg + 120.0 - parallel90LongestCutLength;

  /// Stock maximum is usable only if the selected 90 can be marked with the
  /// documented setup. No undocumented grip allowance is inferred here.
  double? get parallel90MaxFittingLegLength {
    if (_allConduits.isEmpty || parallel90Stub <= 0) return null;
    final maximum = parallel90MaxLegLength;
    return maximum.isFinite && maximum > 0 &&
        maximum + 1e-8 >= parallel90MinimumLegLength ? maximum : null;
  }

  /// MAX STUB keeps the entered leg fixed. For hydraulic one-shot shoes,
  /// reserve the published stub/mark minimum on EVERY pipe before accepting it.
  double? maximumKickStub({double? fallbackMinimum}) {
    if (_allConduits.isEmpty || kickStubLength < 0) return null;
    final longest = _allConduits.map((p) => p.ol).reduce(math.max);
    if (!longest.isFinite || longest <= 0) return null;
    final delta = RunSegment.stockStickLength - longest;
    final candidate = kickStubLength + delta;
    if (!candidate.isFinite || candidate < (fallbackMinimum ?? benderTakeup)) return null;
    for (final p in _allConduits) {
      final shoe = bending_data.hydraulicShoeSetup(
        p.benderBrand ?? benderBrand ?? '', _pipeSizeKey(p.size));
      if (shoe?.calculationsSupported != true) continue;
      final takeup = p.benderTakeup ?? benderTakeup;
      final type = p.conduitType == BoxLayoutConduitType.grc
          ? bending_data.ConduitType.rigid : bending_data.ConduitType.emt;
      final stub = p.markA + takeup + delta;
      final minimum = math.max(shoe!.minimumStub(type), takeup + shoe.minimumMark(type));
      if (stub < minimum - 1e-8) return null;
      final referenceTakeup = _kick90RackStyle == Kick90RackStyle.perpendicular
          ? (_allConduits.first.benderTakeup ?? benderTakeup) : takeup;
      final reverse = _kick90RackStyle == Kick90RackStyle.sameAngle && isBenderDirectionReversed;
      final shift = bending_data.convertCenterMarkToBenderReference(centerMark: 0,
        method: bendingMethod, clr: kickCLR, deduct: referenceTakeup,
        pipeOD: kickPipeOD, angleDeg: p.angle, reverse: reverse);
      final bender = bending_data.Bender(brand: p.benderBrand ?? benderBrand ?? '',
        conduitSize: _pipeSizeKey(p.size), conduitType: type,
        deduct: takeup, clr: p.benderCLR ?? kickCLR, gain: p.benderGain ?? benderGain);
      final findings = fit.checkKickBenderFit(bender: bender, stub: stub,
        pipeOD: p.pipeOD ?? kickPipeOD, angle: p.angle,
        center: p.markB - shift + delta, pieceLength: p.ol + delta);
      if (findings.any((f) => const {'invalid', 'stubMinimum', 'saddleMarkMinimum',
          'curveOverlap', 'curveOutsidePiece', 'pieceLength'}.contains(f.code))) return null;
    }
    return candidate;
  }

  /// Separate straight pieces beyond a finished vertical bend. The bend's
  /// marks stay unchanged; a destination behind its end requires a shorter bend.
  static List<double>? verticalPanelStraightCuts({
    required double backOf90, required double entryHeight,
    required double bentLength, required bool up,
  }) {
    if (![backOf90, entryHeight, bentLength].every((n) => n.isFinite) ||
        entryHeight < 0 || bentLength <= 0) return null;
    final remaining = (entryHeight - backOf90) * (up ? 1 : -1) - bentLength;
    if (remaining < -1e-8) return null;
    if (remaining <= 1e-8) return const [];
    final whole = (remaining / RunSegment.stockStickLength).floor();
    final tail = remaining - whole * RunSegment.stockStickLength;
    return [
      ...List.filled(whole, RunSegment.stockStickLength),
      if (tail > 1e-8) tail,
    ];
  }

  ({double bentDrop, List<double> straightCuts})? planPanelDrop90(double? bentDrop) {
    final maximum = math.min(parallel90Leg, parallel90MaxLegLength);
    final drop = bentDrop ?? maximum;
    if (!drop.isFinite || drop <= 0 || drop > maximum + 1e-8) return null;
    if (drop < parallel90MinimumLegLength - 1e-8) return null;
    final remaining = parallel90Leg - drop;
    if (remaining <= 1e-8) return (bentDrop: parallel90Leg, straightCuts: const []);
    const stock = RunSegment.stockStickLength;
    final fullSticks = (remaining / stock).floor();
    final last = remaining - fullSticks * stock;
    return (bentDrop: drop, straightCuts: [
      ...List.filled(fullSticks, stock),
      if (last > 1e-8) last,
    ]);
  }

  double get parallel90MinimumLegLength {
    var minimum = 1 / 16;
    var markMinimum = 1 / 16;
    var allCanMarkFromBefore90 = true;
    for (var i = 0; i < _allConduits.length; i++) {
      final pipe = _allConduits[i];
      final progression = _parallel90Progression(i);
      final room = _parallel90BendEnvelope(pipe) - progression;
      if (parallel90Stub < room) return double.infinity;
      final markSide = _parallel90RequiredMarkSide(pipe) - progression;
      minimum = math.max(minimum, room);
      markMinimum = math.max(markMinimum, markSide);
      allCanMarkFromBefore90 = allCanMarkFromBefore90 && parallel90Stub >= markSide - 1e-8;
    }
    if (!allCanMarkFromBefore90) minimum = math.max(minimum, markMinimum);
    return (minimum * 16).ceilToDouble() / 16;
  }

  /// Keep the 90 on one stick for every assigned bender. Any remaining rise
  /// is made of separate straight pieces measured from the original box.
  ({double stub, double leg, double straightRise, List<double> riserCuts,
    double? fullRiserClearance})?
      planBoxStart90({
    required double rise,
    required double run,
    required bool fullStick,
    required double horizontalSupport,
  }) {
    if (!rise.isFinite || rise <= 0 || !run.isFinite ||
        !horizontalSupport.isFinite || _allConduits.isEmpty) {
      return null;
    }
    final minGain = _allConduits
        .map((pipe) => pipe.benderGain ?? benderGain)
        .reduce(math.min);
    final envelope = _allConduits.map(_parallel90BendEnvelope).reduce(math.max);
    final markSide = _allConduits.map(_parallel90RequiredMarkSide)
        .reduce(math.max);
    final budget = RunSegment.stockStickLength + minGain;
    final minimumRun = math.max(
        horizontalSupport > 0 ? horizontalSupport + 2 : 0.0,
        math.max(envelope, 1 / 16));
    final stock = RunSegment.stockStickLength;
    final remainingRise = rise % stock;
    final remainingRun = budget - remainingRise;
    final maxTakeUp = _allConduits
        .map((pipe) => pipe.benderTakeup ?? benderTakeup)
        .reduce(math.max);
    // Leave a foot beyond take-up or the bend envelope, whichever is larger.
    final minimumBentRise = math.max(math.max(envelope, maxTakeUp) + 12, markSide);
    final maxPipeBentRise = minimumBentRise.ceilToDouble();
    final maxPipeRun = budget - maxPipeBentRise;
    final shortenLastRiser = fullStick && rise >= 2 * stock &&
        remainingRise < minimumBentRise && maxPipeRun >= minimumRun &&
        math.max(maxPipeBentRise, maxPipeRun) >= markSide;
    final useWholeRiser = rise >= stock && remainingRise >= envelope + 12 &&
        remainingRun >= envelope + 2 &&
        math.max(remainingRise, remainingRun) >= markSide;
    final leg = fullStick
        ? (shortenLastRiser
            ? maxPipeRun
            : useWholeRiser
                ? remainingRun
                : math.max(minimumRun, rise < stock ? budget - rise : 36.0))
        : run;
    final availableStub = budget - leg;
    final stub = fullStick && useWholeRiser
        ? remainingRise
        : math.min(rise, availableStub);
    if (stub <= 0 || leg <= 0) return null;
    if (fullStick || stub < rise) {
      if (math.min(stub, leg) < envelope ||
          math.max(stub, leg) < markSide ||
          (stub < rise && stub <= envelope)) return null;
    }
    final extraRise = rise - stub;
    if (extraRise < 1e-8) {
      return (stub: rise, leg: leg, straightRise: rise, riserCuts: const [],
          fullRiserClearance: null);
    }
    var remaining = extraRise;
    final riserCuts = <double>[];
    while (remaining > stock + 1e-8) {
      riserCuts.add(stock);
      remaining -= stock;
    }
    // Keep the last straight piece usable when a near-full stick would
    // otherwise leave a tiny cut immediately before the bend.
    const preferredTail = 12.0;
    if (riserCuts.isNotEmpty && remaining < preferredTail) {
      final adjustment = ((preferredTail - remaining) * 16).ceil() / 16;
      riserCuts[riserCuts.length - 1] -= adjustment;
      remaining += adjustment;
    }
    riserCuts.add(remaining);
    return (
      stub: stub,
      leg: leg,
      straightRise: rise - envelope,
      riserCuts: riserCuts,
      fullRiserClearance: shortenLastRiser ? remainingRise : null,
    );
  }

  double _parallel90MarkClearance(ConduitData pipe) =>
      bending_data.minimum90MarkFromEnd(
        brand: pipe.benderBrand ?? benderBrand,
        size: _pipeSizeKey(pipe.size),
        conduitType: pipe.conduitType == BoxLayoutConduitType.grc
            ? bending_data.ConduitType.rigid
            : bending_data.ConduitType.emt,
      ) ?? 0;

  double _parallel90RequiredMarkSide(ConduitData pipe) {
    final takeup = pipe.benderTakeup ?? benderTakeup;
    final existing = takeup + _parallel90MarkClearance(pipe);
    final shoe = bending_data.hydraulicShoeSetup(
      pipe.benderBrand ?? benderBrand ?? '', _pipeSizeKey(pipe.size));
    if (shoe?.calculationsSupported != true) return existing;
    final type = pipe.conduitType == BoxLayoutConduitType.grc
        ? bending_data.ConduitType.rigid : bending_data.ConduitType.emt;
    return math.max(existing, math.max(shoe!.minimumStub(type), takeup + shoe.minimumMark(type)));
  }

  double _parallel90BendEnvelope(ConduitData pipe) {
    // The outside dimensions must accommodate the outside radius of the bend.
    final radius = pipe.benderCLR ?? kickCLR;
    final diameters = pipe.conduitType == BoxLayoutConduitType.grc
        ? bending_data.grcOD
        : bending_data.emtOD;
    final diameter = diameters[_pipeSizeKey(pipe.size)] ?? pipe.pipeOD ?? 0;
    return radius > 0 && diameter > 0 ? radius + diameter / 2 : 0;
  }

  double _parallel90Progression(int index) {
    if (_isFromBox || index >= _pipeProgressionOffsets.length) return 0;
    final sideways = _parallel90Direction == 'left' ||
        _parallel90Direction == 'right';
    final wallKick = _parallel90IncomingWallKick;
    if (wallKick == null) return sideways ? _pipeProgressionOffsets[index] : 0;
    if (sideways) return 0;

    final savedSpacing = wallKick.savedResult!.progression;
    final spacing = savedSpacing.length == _pipeProgressionOffsets.length
        ? savedSpacing : _pipeProgressionOffsets;
    return _wall90InsideIsLast
        ? spacing.last - spacing[index] : spacing[index] - spacing.first;
  }

  String? get parallel90ClearanceWarning {
    if (_calcMode != RackCalcMode.parallel90 ||
        parallel90Stub <= 0 || parallel90Leg <= 0) return null;
    final warnings = <String>[];
    for (var i = 0; i < _allConduits.length; i++) {
      final pipe = _allConduits[i];
      final progression = _parallel90Progression(i);
      final minimumInput = _parallel90BendEnvelope(pipe) - progression;
      final stubTooShort = parallel90Stub < minimumInput;
      final legTooShort = parallel90Leg < minimumInput;
      final pipeLabel = 'P${i + 1} (${inchFmt(parseInches(pipe.size))})';
      final before90 = _isFromBox ? 'finished rise' : 'Distance to Back of 90';
      final after90 = _isFromBox ? 'finished run' : 'Distance After 90';
      if (stubTooShort || legTooShort) {
        final dimension = stubTooShort && legTooShort
            ? '$before90 and $after90 each'
            : stubTooShort ? before90 : after90;
        warnings.add('$pipeLabel: The bend radius needs more room. '
            'Increase $dimension to at least ${_minimumRackInches(minimumInput)}.');
      }

      final clearance = _parallel90MarkClearance(pipe);
      final takeup = pipe.benderTakeup ?? benderTakeup;
      final minimumMarkInput = takeup + clearance - progression;
      if (math.max(parallel90Stub, parallel90Leg) < minimumMarkInput) {
        warnings.add('$pipeLabel: Neither end has room for Mark A after '
            'bender take-up. Increase either $before90 or $after90 to at least '
            '${_minimumRackInches(minimumMarkInput)}.');
      }
    }
    return warnings.isEmpty ? null : warnings.join('\n');
  }

  // The displayed minimum must be achievable with the fractional keypad.
  String _minimumRackInches(double inches) =>
      inchFmt((inches * 16).ceilToDouble() / 16);

  String parallel90MeasuringEnd(bool fromAfter90) {
    if (_isFromBox) {
      if (fromAfter90) return 'rack end';
      return _runSequence.firstOrNull?.riserCuts.isNotEmpty == true ||
              _savedBoxRiser
          ? 'coupling end' : 'box end';
    }
    return fromAfter90 ? 'left end' : 'right end';
  }

  String? get parallel90MeasuringEndGuide {
    if (_calcMode != RackCalcMode.parallel90) return null;
    final stubPipes = <String>[];
    final legPipes = <String>[];
    for (var i = 0; i < _allConduits.length; i++) {
      final pipe = _allConduits[i];
      (pipe.measureFromTail ? legPipes : stubPipes).add('P${i + 1}');
    }
    if (stubPipes.isEmpty || legPipes.isEmpty) return null;
    return 'Mark A uses both measuring ends on this rack. '
        'From the ${parallel90MeasuringEnd(false)}, measure ${stubPipes.join(', ')}. '
        'From the ${parallel90MeasuringEnd(true)}, measure ${legPipes.join(', ')}. '
        'Check any clearance warnings before marking.';
  }

  bool _parallel90FromTail(double leg, {bool? preferTail}) {
    final preferredTail = preferTail ?? leg < 60.0;
    final inputsReady = parallel90Stub > 0 && leg > 0;
    var allFitPreferredEnd = inputsReady;
    var allFitAlternateEnd = inputsReady;
    for (var i = 0; i < _allConduits.length; i++) {
      final pipe = _allConduits[i];
      final progression = _parallel90Progression(i);
      final minimumSide = _parallel90BendEnvelope(pipe) - progression;
      final minimumMarkSide = _parallel90RequiredMarkSide(pipe) - progression;
      final bendFits = math.min(parallel90Stub, leg) >= minimumSide;
      final preferredSide = preferredTail ? leg : parallel90Stub;
      final alternateSide = preferredTail ? parallel90Stub : leg;
      allFitPreferredEnd =
          allFitPreferredEnd && bendFits && preferredSide >= minimumMarkSide;
      allFitAlternateEnd =
          allFitAlternateEnd && bendFits && alternateSide >= minimumMarkSide;
    }
    return !allFitPreferredEnd && allFitAlternateEnd ? !preferredTail : preferredTail;
  }

  void _calculateParallel90s() {
    final fromTail = _parallel90FromTail(parallel90Leg);

    for (int i = 0; i < _allConduits.length; i++) {
      final pipe = _allConduits[i];
      final spacingOffset = _parallel90Progression(i);

      final double currentGain = pipe.benderGain ?? benderGain;
      final double currentTakeup = pipe.benderTakeup ?? benderTakeup;

      final double totalStub = parallel90Stub + spacingOffset;
      final double totalLeg = parallel90Leg + spacingOffset;

      pipe.markA = (fromTail ? totalLeg : totalStub) - currentTakeup;
      pipe.measureFromTail = fromTail;

      pipe.ol = totalStub + totalLeg - currentGain;
      pipe.markB = 0.0;
    }
  }

  void _calculateOffsetRack() {
    if (_allConduits.isEmpty) return;

    final firstPipe = _allConduits.first;

    if (bendAngle <= 0 || !bendAngle.isFinite) {
      for (var p in _allConduits) {
        p.markA = 0;
        p.markB = 0;
        p.ol = 0;
        p.angle = 0;
      }
      return;
    }

    final layout = bending_data.calculateOffsetLayout(
      verticalOffset: offsetHeight,
      angleDeg: bendAngle,
      distanceToObstruction: offsetDistance,
      requestedFinishedOverallLength: overallLength,
      layoutDirection: offsetLayoutDirection,
      useFullStick: _isFullStick,
    );

    for (int i = 0; i < _allConduits.length; i++) {
      final pipe = _allConduits[i];
      final spacingOffset =
          i < _pipeProgressionOffsets.length ? _pipeProgressionOffsets[i] : 0.0;

      final pDeduct = pipe.benderTakeup ?? benderTakeup;
      final pCLR = pipe.benderCLR ?? kickCLR;
      final pOD = pipe.pipeOD ?? kickPipeOD;

      // Progression belongs to the physical pipe identity, independent of which
      // end the rack strip is viewed from. The mirrored Left/Right views keep
      // P1 as the reference pipe; both marks increase together toward P2, P3...
      final markShift = (_offsetDirectionSign == 0 || _offsetDirectionSign == 2)
          ? 0.0
          : spacingOffset * _tanHalf(bendAngle);

      pipe.angle = bendAngle;
      pipe.ol = layout.cutLength;
      pipe.measureFromTail = false;

      final double arrowMarkA = layout.markA + markShift;
      final double arrowMarkB = layout.markB + markShift;

      if (isArrowMethod) {
        // ARROW METHOD: Distance to Obstruction + Shrink (108" in example)
        pipe.markA = arrowMarkA;
        pipe.markB = arrowMarkB;
      } else if (pCLR > 0) {
        final centers = bending_data.calculateOffsetCenterMarks(
          layout: layout,
          layoutDirection: offsetLayoutDirection,
          clr: pCLR,
          angleDeg: bendAngle,
        );
        pipe.markA = bending_data.convertCenterMarkToBenderReference(
          centerMark: centers.markA + markShift,
          method: bendingMethod,
          clr: pCLR,
          deduct: pDeduct,
          pipeOD: pOD,
          angleDeg: bendAngle,
          reverse: isBenderDirectionReversed,
        );
        pipe.markB = bending_data.convertCenterMarkToBenderReference(
          centerMark: centers.markB + markShift,
          method: bendingMethod,
          clr: pCLR,
          deduct: pDeduct,
          pipeOD: pOD,
          angleDeg: bendAngle,
          reverse: isBenderDirectionReversed,
        );
      } else {
        // Fallback for missing bender data
        pipe.markA = arrowMarkA;
        pipe.markB = arrowMarkB;
      }
    }
  }

  void _calculateRollingOffsetRack() {
    if (_allConduits.isEmpty) return;

    if (bendAngle <= 0 || !bendAngle.isFinite) {
      for (var p in _allConduits) {
        p.markA = 0;
        p.markB = 0;
        p.ol = 0;
        p.angle = 0;
      }
      return;
    }

    final layout = bending_data.calculateOffsetLayout(
      verticalOffset: offsetHeight,
      horizontalRoll: offsetHorizontal,
      angleDeg: bendAngle,
      distanceToObstruction: offsetDistance,
      requestedFinishedOverallLength: overallLength,
      layoutDirection: offsetLayoutDirection,
      useFullStick: _isFullStick,
    );

    for (int i = 0; i < _allConduits.length; i++) {
      final pipe = _allConduits[i];
      final spacingOffset =
          i < _pipeProgressionOffsets.length ? _pipeProgressionOffsets[i] : 0.0;

      final pDeduct = pipe.benderTakeup ?? benderTakeup;
      final pCLR = pipe.benderCLR ?? kickCLR;
      final pOD = pipe.pipeOD ?? kickPipeOD;

      // Rolling keeps P1 at the right of the forward-looking strut for both
      // directions. Moving left across that fixed rack subtracts the half-angle
      // progression for a Left roll and adds it for a Right roll. P1 is unchanged.
      final markShift = (_offsetDirectionSign == 0 || _offsetDirectionSign == 2)
          ? 0.0
          : _offsetDirectionSign * spacingOffset * _tanHalf(bendAngle);

      pipe.measureFromTail = false;
      pipe.angle = bendAngle;
      pipe.ol = layout.cutLength;

      if (isArrowMethod) {
        pipe.markA = layout.markA + markShift;
        pipe.markB = layout.markB + markShift;
      } else if (pCLR > 0) {
        final centers = bending_data.calculateOffsetCenterMarks(
          layout: layout,
          layoutDirection: offsetLayoutDirection,
          clr: pCLR,
          angleDeg: bendAngle,
        );
        pipe.markA = bending_data.convertCenterMarkToBenderReference(
          centerMark: centers.markA + markShift,
          method: bendingMethod,
          clr: pCLR,
          deduct: pDeduct,
          pipeOD: pOD,
          angleDeg: bendAngle,
          reverse: isBenderDirectionReversed,
        );
        pipe.markB = bending_data.convertCenterMarkToBenderReference(
          centerMark: centers.markB + markShift,
          method: bendingMethod,
          clr: pCLR,
          deduct: pDeduct,
          pipeOD: pOD,
          angleDeg: bendAngle,
          reverse: isBenderDirectionReversed,
        );
      } else {
        pipe.markA = layout.markA + markShift;
        pipe.markB = layout.markB + markShift;
      }
    }
  }

  double _shrink(double height, double angle) => height * _tanHalf(angle);
  double _tanHalf(double angle) => math.tan(_degreesToRadians(angle / 2.0));
  double _degreesToRadians(double deg) => deg * math.pi / 180.0;
  String _pipeSizeKey(String displaySize) {
    final s = displaySize.replaceAll('"', '').trim();
    switch (s) {
      case '1/2':
        return '0.5';
      case '3/4':
        return '0.75';
      case '1':
        return '1.0';
      case '1 1/4':
        return '1.25';
      case '1 1/2':
        return '1.5';
      case '2':
        return '2.0';
      case '2 1/2':
        return '2.5';
      case '3':
        return '3.0';
      case '3 1/2':
        return '3.5';
      case '4':
        return '4.0';
      default:
        final d = double.tryParse(s);
        if (d != null) {
          return d.toString().contains('.')
              ? d.toString()
              : '${d.toString()}.0';
        }
        return '0.5';
    }
  }

  double get c2cSpacing => centerToCenterSpacing;
  double get boxSpacingDisplayValue => boxSpacing;
  double get stubLength => parallel90Stub;
  double get legLength => parallel90Leg;
  bool get isRollingMode =>
      _calcMode == RackCalcMode.rollingOffset ||
      _calcMode == RackCalcMode.parallelRollingOffset;

  double graduationForPipe(int index) {
    if (index <= 0 || index >= _allConduits.length) return 0.0;

    // Difference from previous pipe
    final double stepShift =
        _allConduits[index].markA - _allConduits[index - 1].markA;

    return stepShift;
  }

  // --- Static Helpers ---
  static double parseInches(String text) {
    if (text.isEmpty) return 0.0;
    try {
      text = text.replaceAll('"', '').replaceAll('°', '').trim();
      double total = 0.0;
      if (text.contains(' ')) {
        final parts = text.split(' ');
        total += double.tryParse(parts[0]) ?? 0.0;
        if (parts.length > 1 && parts[1].contains('/')) {
          final fracParts = parts[1].split('/');
          final num = double.tryParse(fracParts[0]) ?? 0.0;
          final den = double.tryParse(fracParts[1]) ?? 1.0;
          if (den != 0) total += num / den;
        }
      } else if (text.contains('/')) {
        final fracParts = text.split('/');
        final num = double.tryParse(fracParts[0]) ?? 0.0;
        final den = double.tryParse(fracParts[1]) ?? 1.0;
        if (den != 0) total += num / den;
      } else {
        total = double.tryParse(text) ?? 0.0;
      }
      return total;
    } catch (_) {
      return 0.0;
    }
  }

  static String feetInchFmt(double inches) {
    if (inches == 0) return '0"';
    if (!inches.isFinite) return '—';

    final int feet = (inches / 12).floor();
    final double remainingInches = inches % 12;

    if (feet == 0) return inchFmt(remainingInches);
    if (remainingInches == 0) return "$feet'";

    return "$feet' ${inchFmt(remainingInches)}";
  }

  /// Allow 1 5/8 inches at each end, then round up to an even inch.
  static double suggestedStrutLength(double pipeWidth) =>
      ((pipeWidth + 3.25) / 2).ceilToDouble() * 2;

  static String inchFmt(double x, {bool addInchMark = true}) {
    if (x == 0) return addInchMark ? '0"' : '0';
    if (!x.isFinite) return '—';
    final sign = x < 0 ? -1 : 1;
    double ax = x.abs();
    int whole = ax.floor();
    double frac = ax - whole;
    int sixteenths = (frac * 16).round();
    if (sixteenths == 16) {
      whole += 1;
      sixteenths = 0;
    }
    String fracStr = '';
    if (sixteenths > 0) {
      int g = _gcd(sixteenths, 16);
      int num = sixteenths ~/ g;
      int den = 16 ~/ g;
      fracStr = '$num/$den';
    }
    final body = (whole == 0 && fracStr.isNotEmpty)
        ? fracStr
        : (fracStr.isNotEmpty ? '$whole $fracStr' : '$whole');
    return '${sign < 0 ? '-' : ''}$body${addInchMark ? '"' : ''}';
  }

  static int _gcd(int a, int b) {
    while (b != 0) {
      final t = b;
      b = a % b;
      a = t;
    }
    return a.abs();
  }
}

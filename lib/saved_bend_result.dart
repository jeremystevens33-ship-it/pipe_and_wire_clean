/// Immutable values captured at commit time, never recalculated during review.
class SavedPipeResult {
  final String size, conduitType;
  final double markA, markB, markC, markD, angle;
  final bool measureFromTail;
  final String? bender;
  final double gain, takeup, clr, od;
  final double startAllowance, endAllowance;
  const SavedPipeResult({required this.size, required this.conduitType,
    required this.markA, required this.markB, required this.markC,
    required this.markD, required this.angle, required this.measureFromTail,
    required this.bender, required this.gain, required this.takeup,
    required this.clr, required this.od,
    this.startAllowance = 0, this.endAllowance = 0});

  Map<String, Object?> toJson() => {
    'size': size, 'type': conduitType, 'a': markA, 'b': markB, 'c': markC,
    'd': markD, 'angle': angle, 'fromTail': measureFromTail, 'bender': bender,
    'gain': gain, 'takeup': takeup, 'clr': clr, 'od': od,
    if (startAllowance != 0 || endAllowance != 0) ...{
      'startAllowance': startAllowance, 'endAllowance': endAllowance,
    },
  };

  factory SavedPipeResult.fromJson(Map<String, dynamic> data) => SavedPipeResult(
    size: data['size'] as String, conduitType: data['type'] as String,
    markA: (data['a'] as num).toDouble(), markB: (data['b'] as num).toDouble(),
    markC: (data['c'] as num).toDouble(), markD: (data['d'] as num).toDouble(),
    angle: (data['angle'] as num).toDouble(), measureFromTail: data['fromTail'] as bool,
    bender: data['bender'] as String?, gain: (data['gain'] as num).toDouble(),
    takeup: (data['takeup'] as num).toDouble(), clr: (data['clr'] as num).toDouble(),
    od: (data['od'] as num).toDouble(),
    startAllowance: (data['startAllowance'] as num?)?.toDouble() ?? 0,
    endAllowance: (data['endAllowance'] as num?)?.toDouble() ?? 0,
  );
}

class SavedBendResult {
  final String mode;
  final List<SavedPipeResult> pipes;
  final List<double> progression;
  final List<double> panelStraightCuts;
  final Map<String, double> inputs;
  final Map<String, String> settings;
  SavedBendResult({required this.mode, required List<SavedPipeResult> pipes,
    required List<double> progression, required Map<String, double> inputs,
    required Map<String, String> settings, List<double> panelStraightCuts = const []})
    : pipes = List.unmodifiable(pipes), progression = List.unmodifiable(progression),
      panelStraightCuts = List.unmodifiable(panelStraightCuts),
      inputs = Map.unmodifiable(inputs), settings = Map.unmodifiable(settings);

  Map<String, Object?> toJson() => {
    'mode': mode, 'pipes': pipes.map((pipe) => pipe.toJson()).toList(),
    'progression': progression, 'inputs': inputs, 'settings': settings,
    'panelStraightCuts': panelStraightCuts,
  };

  factory SavedBendResult.fromJson(Map<String, dynamic> data) {
    final pipes = data['pipes'] as List;
    final progression = data['progression'] as List;
    if (pipes.isEmpty || pipes.length > 24 || progression.length != pipes.length) {
      throw const FormatException('Invalid rack pipe count or spacing.');
    }
    final cuts = (data['panelStraightCuts'] as List? ?? const [])
        .map((length) => (length as num).toDouble()).toList();
    if (cuts.any((cut) => cut <= 0 || cut > 120)) {
      throw const FormatException('Invalid straight cut length.');
    }
    return SavedBendResult(
      mode: data['mode'] as String,
      pipes: pipes.map((pipe) => SavedPipeResult.fromJson(pipe as Map<String, dynamic>)).toList(),
      progression: progression.map((offset) => (offset as num).toDouble()).toList(),
      inputs: (data['inputs'] as Map<String, dynamic>).map(
          (key, value) => MapEntry(key, (value as num).toDouble())),
      settings: Map<String, String>.from(data['settings'] as Map),
      panelStraightCuts: cuts,
    );
  }
}

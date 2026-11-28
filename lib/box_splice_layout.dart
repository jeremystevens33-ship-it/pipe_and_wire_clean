import 'dart:math' as math;

/// Nearest vertical positions with a minimum gap. Inputs are already ordered by
/// their connected endpoints. Only drawing positions change, never connections.
List<double> arrangeBoxSplices(List<double> targets, double height,
    {double gap = 48, double padding = 36}) {
  if (targets.isEmpty) return [];
  final upper =
      math.max(padding, height - padding - (targets.length - 1) * gap);
  final blocks = <({double sum, int count})>[];
  for (var i = 0; i < targets.length; i++) {
    blocks.add((sum: targets[i] - i * gap, count: 1));
    while (blocks.length > 1) {
      final last = blocks.last, previous = blocks[blocks.length - 2];
      if (previous.sum / previous.count <= last.sum / last.count) break;
      blocks.removeLast();
      blocks.removeLast();
      blocks.add(
          (sum: previous.sum + last.sum, count: previous.count + last.count));
    }
  }
  final result = <double>[];
  for (final block in blocks) {
    final base = (block.sum / block.count).clamp(padding, upper);
    for (var j = 0; j < block.count; j++) {
      result.add(base + result.length * gap);
    }
  }
  return result;
}

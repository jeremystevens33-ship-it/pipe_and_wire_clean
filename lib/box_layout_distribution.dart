import 'dart:math' as math;
import 'box_layout_group_move.dart';

class BoxDistribution {
  BoxDistribution(this.centers, this.indices, this.clearGap, this.centerSpacing,
      this.error);
  final List<double> centers;
  final List<int> indices;
  final double clearGap;
  final double? centerSpacing;
  final String? error;
  bool get canApply => error == null;
}

/// Keep the endpoint centers and all outside conduits unchanged. Interior
/// identities retain their physical order; exact values are not independently
/// rounded, which would spoil equal gaps or the fixed endpoint positions.
BoxDistribution distributeBoxConduits(
    List<double> centers, List<double> diameters, int endpointA, int endpointB,
    {required bool equalCenters}) {
  if (centers.length != diameters.length ||
      centers.any((x) => !x.isFinite) ||
      diameters.any((d) => !d.isFinite || d <= 0) ||
      endpointA == endpointB ||
      endpointA < 0 ||
      endpointB < 0 ||
      endpointA >= centers.length ||
      endpointB >= centers.length) {
    throw ArgumentError('Choose two valid endpoint conduits.');
  }
  final order = boxConduitOrder(centers);
  final start = math.min(order.indexOf(endpointA), order.indexOf(endpointB));
  final end = math.max(order.indexOf(endpointA), order.indexOf(endpointB));
  final indices = order.sublist(start, end + 1);
  final result = List<double>.of(centers);
  if (indices.length < 3) {
    return BoxDistribution(result, indices, 0, null,
        'Choose endpoints with at least one conduit between them.');
  }
  final first = indices.first, last = indices.last;
  final distance = centers[last] - centers[first];
  final intervals = indices.length - 1;
  double? pitch;
  if (equalCenters) {
    pitch = distance / intervals;
    for (var i = 1; i < intervals; i++) {
      result[indices[i]] = centers[first] + i * pitch;
    }
  } else {
    final used = diameters[first] / 2 +
        diameters[last] / 2 +
        indices
            .skip(1)
            .take(indices.length - 2)
            .fold(0.0, (sum, i) => sum + diameters[i]);
    final gap = (distance - used) / intervals;
    var x = centers[first];
    for (var i = 1; i < intervals; i++) {
      x += diameters[indices[i - 1]] / 2 + gap + diameters[indices[i]] / 2;
      result[indices[i]] = x;
    }
  }
  var smallestGap = double.infinity;
  for (var i = 1; i < indices.length; i++) {
    final a = indices[i - 1], b = indices[i];
    smallestGap = math.min(
        smallestGap, result[b] - result[a] - (diameters[a] + diameters[b]) / 2);
  }
  final error = smallestGap < -1e-8
      ? equalCenters
          ? 'Equal centers would overlap these pipe sizes. Move the endpoints farther apart or try Equal clear gaps.'
          : 'These conduits cannot fit between the fixed endpoints. Move the endpoints farther apart or remove an interior conduit.'
      : null;
  return BoxDistribution(List.unmodifiable(result), List.unmodifiable(indices),
      smallestGap.abs() < 1e-8 ? 0 : smallestGap, pitch, error);
}

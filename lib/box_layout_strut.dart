/// Drawing preview only: round up to an even-inch depth with room past the pipes.
/// This is not a code-based minimum box size or a product selection.
double boxLayoutPreviewDepth(double front) {
  if (!front.isFinite || front < 0) throw ArgumentError.value(front);
  final rounded = ((front + .5) / 2).ceil() * 2.0;
  return rounded < 4 ? 4 : rounded;
}

/// Single-row support projection measured outward from the box-back datum.
/// Profiles are depth, not channel width. No clamp offset or wall offset is
/// assumed. Stacked channels add their selected projections.
class BoxLayoutStrut {
  final double depthIn;
  final int count;
  const BoxLayoutStrut({this.depthIn = .875, this.count = 0});

  double get projectionIn {
    if (!depthIn.isFinite || depthIn <= 0 || count < 0) {
      throw ArgumentError(
          'Use a positive strut depth and a nonnegative count.');
    }
    final projection = depthIn * count;
    if (!projection.isFinite)
      throw ArgumentError('Strut projection is too large.');
    return projection;
  }

  double centerFromBoxBack(double conduitOD) {
    if (!conduitOD.isFinite || conduitOD <= 0) {
      throw ArgumentError('Use the actual positive conduit outside diameter.');
    }
    return projectionIn + conduitOD / 2;
  }
}

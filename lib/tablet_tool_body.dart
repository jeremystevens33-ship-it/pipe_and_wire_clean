import 'dart:math' as math;

import 'package:flutter/widgets.dart';

const double tabletToolWidth = 560;

bool usesTabletLayout(BuildContext context) =>
    MediaQuery.sizeOf(context).shortestSide >= 600;

/// Scale each portrait workspace as one unit so fixed-height pipe graphics,
/// mark labels and buttons stay in proportion. Keep a bounded, scrollable
/// viewport and leave the app bar, system insets and dialogs at native size.
Widget tabletToolBody(
  BuildContext context,
  Widget body, {
  double maxWidth = tabletToolWidth,
  double maxHeight = 800,
  Alignment alignment = const Alignment(0, -0.5),
  bool scaleToFit = true,
}) {
  if (!usesTabletLayout(context)) return body;
  if (!scaleToFit || !maxHeight.isFinite) {
    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
        child: body,
      ),
    );
  }

  return LayoutBuilder(builder: (context, bounds) {
    final width = bounds.maxWidth * .94;
    final scale = math.min(width / maxWidth, bounds.maxHeight / maxHeight)
        .clamp(1.0, 1.8);
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: math.min(maxWidth, width / scale),
          height: bounds.maxHeight / scale,
          child: body,
        ),
      ),
    );
  });
}

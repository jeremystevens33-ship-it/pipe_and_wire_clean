import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Shared bottom guidance: closed on entry, with screen-owned, live content.
/// Visibility belongs to this instance, so opening one screen cannot open another.
class CollapsibleTipsBar extends StatefulWidget {
  const CollapsibleTipsBar({
    super.key,
    this.text,
    this.child,
    this.large = false,
    this.horizontalMargin = 6,
    this.borderColor = const Color(0xFFC0C0C0),
    this.openRequest = 0,
    this.highlightOnce = false,
    this.bottomMargin = 8,
    this.onCollapse,
    this.summary,
    this.topMargin = 4,
    this.expandUp = false,
    this.cornerRadius = 10,
    this.borderWidth = 1.4,
    this.contentHorizontalPadding = 12,
  }) : assert((text == null) != (child == null), 'Provide text or child.');

  final String? text;
  final Widget? child;
  final bool large;
  final double horizontalMargin;
  final Color borderColor;
  final int openRequest;
  final bool highlightOnce;
  final double bottomMargin;
  final VoidCallback? onCollapse;
  final String? summary;
  final double topMargin;
  final bool expandUp;
  final double cornerRadius, borderWidth, contentHorizontalPadding;

  static double _summaryRowHeight(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(15) * 2.5 + 12;

  static double collapsedSummaryHeight(BuildContext context,
          {double borderWidth = 1.4}) =>
      _summaryRowHeight(context) + 2 * borderWidth;

  @override
  State<CollapsibleTipsBar> createState() => _CollapsibleTipsBarState();
}

class _CollapsibleTipsBarState extends State<CollapsibleTipsBar> {
  bool _expanded = false;

  @override
  void didUpdateWidget(covariant CollapsibleTipsBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.openRequest != oldWidget.openRequest) _expanded = true;
  }

  void _toggle() {
    setState(() => _expanded = !_expanded);
    if (!_expanded) widget.onCollapse?.call();
  }

  @override
  Widget build(BuildContext context) {
    final bar = SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        margin: EdgeInsets.fromLTRB(widget.horizontalMargin, widget.topMargin,
            widget.horizontalMargin, widget.bottomMargin),
        padding:
            EdgeInsets.symmetric(horizontal: widget.contentHorizontalPadding),
        decoration: BoxDecoration(
          color:
              widget.large ? const Color(0xFF29292D) : const Color(0xFF171717),
          borderRadius: BorderRadius.circular(widget.cornerRadius),
          border:
              Border.all(color: widget.borderColor, width: widget.borderWidth),
        ),
        child: LayoutBuilder(builder: (context, constraints) {
          final media = MediaQuery.of(context);
          final budget =
              math.min(constraints.maxHeight, media.size.height * .30);
          final contentHeight = math.max(
              32.0, math.min(220.0, budget - 76 - media.padding.bottom));
          final header = Semantics(
            button: true,
            expanded: _expanded,
            child: InkWell(
              onTap: _toggle,
              borderRadius: BorderRadius.circular(widget.cornerRadius),
              child: SizedBox(
                height: widget.summary == null
                    ? 48
                    : CollapsibleTipsBar._summaryRowHeight(context),
                child: Row(children: [
                  Expanded(
                    child: Text(
                      widget.summary ?? (_expanded ? 'Hide tips' : 'Show tips'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: widget.summary == null ? 16 : 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: _expanded ? 'Hide tips' : 'Show tips',
                    onPressed: _toggle,
                    icon: Icon(
                      _expanded
                          ? Icons.keyboard_arrow_down
                          : Icons.keyboard_arrow_up,
                      color: Colors.white,
                    ),
                  ),
                ]),
              ),
            ),
          );
          final details = Padding(
            padding: widget.expandUp
                ? const EdgeInsets.only(top: 12)
                : const EdgeInsets.only(bottom: 12),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: contentHeight),
              child: SingleChildScrollView(
                key: ValueKey(widget.openRequest),
                child: widget.child ??
                    Text(widget.text!,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: widget.large ? 18 : 16,
                          height: widget.large ? 1.45 : 1.3,
                        )),
              ),
            ),
          );
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.expandUp && _expanded) details,
              header,
              if (!widget.expandUp && _expanded) details,
            ],
          );
        }),
      ),
    );
    if (!widget.highlightOnce || MediaQuery.disableAnimationsOf(context)) {
      return bar;
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 850),
      child: bar,
      builder: (context, progress, child) => CustomPaint(
        foregroundPainter:
            _TipsSwirl(progress, widget.horizontalMargin, widget.bottomMargin),
        child: child,
      ),
    );
  }
}

class _TipsSwirl extends CustomPainter {
  const _TipsSwirl(this.progress, this.margin, this.bottomMargin);

  final double progress;
  final double margin;
  final double bottomMargin;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress >= 1 ||
        size.width <= margin * 2 + 2 ||
        size.height <= bottomMargin + 6) {
      return;
    }
    final border = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTRB(margin + .7, 4.7, size.width - margin - .7,
            size.height - bottomMargin - .7),
        const Radius.circular(9.3),
      ));
    final metric = border.computeMetrics().first;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    final fade = math.min(1.0, (1 - progress) * 10);
    for (var i = 0; i < 12; i++) {
      final start = (progress - (12 - i) * .012) * metric.length;
      final end = start + .012 * metric.length;
      if (end <= 0) continue;
      paint.color = Colors.white.withValues(alpha: fade * (i + 1) / 12);
      canvas.drawPath(metric.extractPath(math.max(0.0, start), end), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _TipsSwirl oldDelegate) =>
      progress != oldDelegate.progress ||
      margin != oldDelegate.margin ||
      bottomMargin != oldDelegate.bottomMargin;
}

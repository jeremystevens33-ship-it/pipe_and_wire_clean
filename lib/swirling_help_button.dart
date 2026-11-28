import 'package:flutter/material.dart';

class SwirlingHelpButton extends StatefulWidget {
  const SwirlingHelpButton(
      {super.key,
      required this.child,
      required this.tooltip,
      required this.onPressed});
  final Widget child;
  final String tooltip;
  final VoidCallback onPressed;
  @override
  State<SwirlingHelpButton> createState() => _SwirlingHelpButtonState();
}

class _SwirlingHelpButtonState extends State<SwirlingHelpButton>
    with SingleTickerProviderStateMixin {
  late final _animation =
      AnimationController(vsync: this, duration: const Duration(seconds: 3));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _animation.stop();
    } else if (!_animation.isAnimating) {
      _animation.repeat();
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
      width: 48,
      height: 48,
      child: Stack(alignment: Alignment.center, children: [
        IgnorePointer(
            child: RotationTransition(
                turns: _animation,
                child: ShaderMask(
                    shaderCallback: (rect) => const SweepGradient(colors: [
                          Colors.transparent,
                          Colors.white,
                          Colors.transparent
                        ], stops: [
                          0,
                          .5,
                          1
                        ]).createShader(rect),
                    child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: Colors.white, width: 2)))))),
        IconButton(
            tooltip: widget.tooltip,
            onPressed: widget.onPressed,
            icon: widget.child),
      ]));
}

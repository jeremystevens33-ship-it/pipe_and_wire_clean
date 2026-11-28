import 'package:flutter/material.dart';
import 'code_sections/load_calculation_code_screen.dart';

class LoadCodeButton extends StatefulWidget {
  const LoadCodeButton({super.key});
  @override
  State<LoadCodeButton> createState() => _LoadCodeButtonState();
}

class _LoadCodeButtonState extends State<LoadCodeButton>
    with SingleTickerProviderStateMixin {
  late final _animation =
      AnimationController(vsync: this, duration: const Duration(seconds: 3))
        ..repeat();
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
  Widget build(BuildContext context) =>
      Stack(alignment: Alignment.center, children: [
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
                          border: Border.all(color: Colors.white, width: 2))),
                ))),
        TextButton(
            onPressed: () {
              Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                      builder: (_) => const LoadCalculationCodeScreen()));
            },
            child: const Text('NEC',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold))),
      ]);
}

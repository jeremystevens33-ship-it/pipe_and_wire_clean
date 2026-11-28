import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/physics.dart';

final voltageDropLengths = List<int>.unmodifiable([
  for (var feet = 0; feet <= 500; feet += 5) feet,
  for (var feet = 525; feet <= 1000; feet += 25) feet,
]);
final voltageDropLoads = List<int>.unmodifiable([
  0, // Auto
  for (var amps = 1; amps <= 50; amps++) amps,
  for (var amps = 55; amps <= 500; amps += 5) amps,
]);

/// Lower fling friction; FixedExtentScrollPhysics still snaps to a valid value.
class _LongRangeWheelPhysics extends ClampingScrollPhysics {
  const _LongRangeWheelPhysics({super.parent});

  @override
  _LongRangeWheelPhysics applyTo(ScrollPhysics? ancestor) =>
      _LongRangeWheelPhysics(parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    if (position.outOfRange || velocity.abs() < toleranceFor(position).velocity) {
      return super.createBallisticSimulation(position, velocity);
    }
    return ClampingScrollSimulation(position: position.pixels, velocity: velocity,
      friction: .008, tolerance: toleranceFor(position));
  }
}

/// Compact wheel: neighboring values show the scroll direction without extra controls.
class VoltageDropDial extends StatelessWidget {
  const VoltageDropDial({super.key, required this.label, required this.unit,
    required this.controller, required this.items, required this.onChanged,
    this.longRangeFling = false});
  final String label, unit;
  final FixedExtentScrollController controller;
  final List<String> items;
  final ValueChanged<int> onChanged;
  final bool longRangeFling;

  @override
  Widget build(BuildContext context) => Container(
    height: 110,
    decoration: BoxDecoration(color: const Color(0xFF1A1A1A),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: Colors.white38, width: 1.2)),
    child: LayoutBuilder(builder: (context, constraints) => Row(children: [
      Expanded(flex: 4, child: Padding(padding: const EdgeInsets.all(6),
        child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min, children: [
              Text(label, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
              Text(unit, style: const TextStyle(color: Colors.white70, fontSize: 11)),
            ])))),
      Expanded(flex: 5, child: Semantics(label: '$label in $unit', hint: 'Swipe up or down to change',
        child: Stack(alignment: Alignment.center, children: [
          IgnorePointer(child: Container(height: constraints.maxHeight / 3,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(color: Colors.white.withAlpha(16),
              border: const Border.symmetric(horizontal: BorderSide(color: Colors.white54))))),
          ListWheelScrollView.useDelegate(
            key: ValueKey('voltage-drop-$label-wheel'),
            controller: controller,
            itemExtent: (constraints.maxHeight / 3).clamp(10.0, 36.0).toDouble(),
            perspective: .003, diameterRatio: 2.5, overAndUnderCenterOpacity: .45,
            physics: longRangeFling
                ? const FixedExtentScrollPhysics(parent: _LongRangeWheelPhysics())
                : const FixedExtentScrollPhysics(),
            onSelectedItemChanged: (index) { HapticFeedback.selectionClick(); onChanged(index); },
            childDelegate: ListWheelChildBuilderDelegate(childCount: items.length,
              builder: (context, index) => Center(child: FittedBox(fit: BoxFit.scaleDown,
                child: Text(items[index], style: const TextStyle(color: Colors.white,
                  fontSize: 20, fontWeight: FontWeight.w900))))),
          ),
        ]))),
    ])),
  );
}

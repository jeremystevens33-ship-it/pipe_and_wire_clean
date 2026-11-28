import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/load_code_button.dart';
import 'package:pipe_and_wire_clean/load_info_button.dart';

void main() {
  testWidgets('NEC and Info rings continue after more than three rotations',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: false),
            child: child!),
        home: Scaffold(
            appBar:
                AppBar(actions: const [LoadCodeButton(), LoadInfoButton()]))));
    await tester.pump(const Duration(seconds: 13));
    final rings = tester
        .widgetList<RotationTransition>(find.byType(RotationTransition))
        .where((ring) => ring.turns is AnimationController)
        .toList();
    expect(rings.length, 2);
    for (final ring in rings) {
      expect((ring.turns as AnimationController).isAnimating, isTrue);
    }
    await tester.tap(find.byTooltip('About this calculator'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Dwelling Load • 2023 NEC'), findsOneWidget);
    await tester.tap(find.text('DONE'));
    await tester.pump(const Duration(milliseconds: 300));
    for (final ring in rings) {
      expect((ring.turns as AnimationController).isAnimating, isTrue);
    }
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('help rings respect reduced-motion accessibility',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            appBar:
                AppBar(actions: const [LoadCodeButton(), LoadInfoButton()]))));
    await tester.pumpAndSettle();
    for (final ring in tester
        .widgetList<RotationTransition>(find.byType(RotationTransition))
        .where((ring) => ring.turns is AnimationController)) {
      expect((ring.turns as AnimationController).isAnimating, isFalse);
    }
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/power_equations_solver.dart';

void main() {
  testWidgets(
      'load phase uses line voltage presets without treating 208 or 240 as inherently three-phase',
      (t) async {
    SharedPreferences.setMockInitialValues({'job_board_tips_hidden_v1': true});
    t.view.physicalSize = const Size(390, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(const MaterialApp(home: PowerEquationsSolver(initialGoal: 'Amps')));
    await t.pump(const Duration(seconds: 1));
    Finder voltage() => find.descendant(
        of: find.byKey(const ValueKey('Volts-false')),
        matching: find.byType(ListWheelScrollView));
    Future<void> setIndex(int i) async {
      final wheel = t.widget<ListWheelScrollView>(voltage());
      wheel.controller!.jumpTo(wheel.itemExtent * i);
      await t.pump(const Duration(seconds: 1));
    }

    await setIndex(1); // 208 V, single-phase load.
    expect(find.text('1Ø'), findsOneWidget);
    expect(find.text('7.2 Amps'), findsOneWidget);
    await t.tap(find.text('Load phase'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('3Ø'), findsOneWidget);
    expect(
        (t.widget<ListWheelScrollView>(voltage()).childDelegate
                as ListWheelChildBuilderDelegate)
            .childCount,
        3);
    expect(find.text('4.2 Amps'), findsOneWidget);
    await setIndex(1); // 240 V three-phase is a supported delta-system load.
    expect(find.text('3Ø'), findsOneWidget);
    expect(find.text('3.6 Amps'), findsOneWidget);
    await t.tap(find.text('Load phase'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('1Ø'), findsOneWidget);
    expect(
        (t.widget<ListWheelScrollView>(voltage()).controller!
                as FixedExtentScrollController)
            .selectedItem,
        2);
    await setIndex(3); // 277 V line-to-neutral load stays single-phase.
    expect(find.text('1Ø'), findsOneWidget);
    await t.tap(find.text('Load phase'));
    await t.pump(const Duration(seconds: 1));
    expect(
        (t.widget<ListWheelScrollView>(voltage()).controller!
                as FixedExtentScrollController)
            .selectedItem,
        0);
    expect(find.text('4.2 Amps'),
        findsOneWidget); // explicit phase choice moves to 208 V.
    await t.tap(find.byTooltip('Show tips'));
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('PF = watts ÷ VA'), findsOneWidget);
    await t.tap(find.byTooltip('Hide tips'));
    await t.pump(const Duration(seconds: 1));
    final pf = find.descendant(
        of: find.byKey(const ValueKey('P.F.-false')),
        matching: find.byType(ListWheelScrollView));
    final pfWheel = t.widget<ListWheelScrollView>(pf);
    expect((pfWheel.childDelegate as ListWheelChildBuilderDelegate).childCount,
        10);
    pfWheel.controller!
        .jumpTo(pfWheel.itemExtent * 7); // PF 0.8, no zero-PF entry.
    await t.pump(const Duration(seconds: 1));
    expect(find.text('5.2 Amps'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('solve-path-HP')));
    await t.pump(const Duration(seconds: 1));
    expect(pf,
        findsOneWidget); // HP path also exposes the PF used by its equation.
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}

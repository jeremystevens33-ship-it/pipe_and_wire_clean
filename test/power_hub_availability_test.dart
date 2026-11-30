import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/power_equations_solver.dart';
import 'package:pipe_and_wire_clean/keypad_volt_drop.dart';

void main() {
  testWidgets(
      'all five supported AC tools are named and available without placeholders',
      (t) async {
    SharedPreferences.setMockInitialValues({'job_board_tips_hidden_v1': true});
    t.view.physicalSize = const Size(430, 932);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(
        theme: ThemeData.dark(),
        home: const PowerEquationsSolver(initialGoal: 'Amps')));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('AC Lab'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Coming Soon'), findsNothing);
    expect(find.byType(PageView), findsNothing);
    for (final tool in {
      'Z': '11.18 Ω',
      'X': '18.85 Ω',
      'L': '0.0133 H',
      'C': '530.5 µF',
      'f': '15.9 Hz',
    }.entries) {
      final button = find.byKey(ValueKey('ac-tool-${tool.key}'));
      await t.ensureVisible(button);
      await t.tap(button);
      await t.pump(const Duration(seconds: 1));
      expect(find.text(tool.value), findsOneWidget);
      expect(find.text('Show Work'), findsOneWidget);
      expect(t.takeException(), isNull);
    }
    expect(find.text('FREQUENCY FROM XL / L'), findsOneWidget);
    expect(find.text('RESONANT FREQUENCY'), findsNothing);
    await t.tap(find.byKey(const ValueKey('ac-tool-Z')));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    for (final entry in {'Resistance · R': 3.0, 'Reactance · X': 4.0}.entries) {
      await t.ensureVisible(find.text(entry.key));
      await t.pump();
      await t.tap(find.text(entry.key));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      t
          .widget<VoltDropKeypad>(find.byType(VoltDropKeypad))
          .onConfirm(entry.value);
      await t.pump();
      await t.pump(const Duration(seconds: 1));
    }
    expect(find.text('5.00 Ω'), findsOneWidget);
    await t.tap(find.text("Ohm's Law"));
    await t.pump();
    expect(find.byKey(const ValueKey('ohms-solve-circle')), findsOneWidget);
    expect(find.text('COMING SOON'), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}

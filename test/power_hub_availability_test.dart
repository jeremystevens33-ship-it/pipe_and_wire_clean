import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/power_equations_solver.dart';

void main() {
  testWidgets('unfinished goals never display a fabricated zero answer',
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
    for (final goal in ['S', 'R']) {
      await t.tap(find.text(goal));
      await t.pump(const Duration(seconds: 1));
      expect(
          find.textContaining('$goal is not implemented yet'), findsOneWidget);
      expect(find.text('0.0'), findsNothing);
    }
    t.widget<PageView>(find.byType(PageView)).controller!.jumpToPage(1);
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Φ'));
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('Φ is not implemented yet'), findsOneWidget);
    await t.tap(find.text("Ohm's Law"));
    await t.pump();
    expect(find.byKey(const ValueKey('ohms-solve-circle')), findsOneWidget);
    expect(find.text('COMING SOON'), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}

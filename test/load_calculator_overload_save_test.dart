import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/load_calculator2.dart';
import 'package:pipe_and_wire_clean/saved_circuit.dart';

void main() {
  testWidgets(
      'live overload remains visible and can save without keypad confirmation',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: LoadCalculator2()));
    Future<void> tap(Finder finder) async {
      await Scrollable.ensureVisible(tester.element(finder.first),
          alignment: 0.35);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(finder.first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }

    await tap(find.text('3. LOAD INPUTS'));
    final watts = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Watts per Unit');
    await tap(watts);
    for (final key in ['1', '2', '0', '0']) {
      await tester.tap(find.text(key).last);
      await tester.pump();
    }
    final quantity = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Quantity');
    await tap(quantity);
    await tester.tap(find.text('6').last);
    await tester.pump();
    expect(find.text('Live Circuit Preview'), findsOneWidget);
    expect(find.textContaining('OVER CAPACITY'), findsWidgets);
    // Go straight to Results, deliberately leaving the keypad unconfirmed.
    await tap(find.text('5. RESULTS'));
    expect(find.text('Quantity entered'), findsOneWidget);
    expect(find.text('1200W'), findsOneWidget);
    await tap(find.text('SAVE CIRCUIT'));
    expect(find.byType(AlertDialog), findsOneWidget);
    final nameField = find.descendant(
        of: find.byType(AlertDialog), matching: find.byType(TextField));
    expect(tester.widget<TextField>(nameField).controller!.text, isEmpty);
    expect(tester.widget<TextField>(nameField).decoration!.hintText, isNull);
    await tester.enterText(nameField, 'Overloaded lighting');
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 350));
    final saved = (await SavedCircuitStore().read()).single;
    expect(saved.name, 'Overloaded lighting');
    expect(saved.loads.single.quantity, 6);
    expect(saved.loads.single.value, 1200);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}

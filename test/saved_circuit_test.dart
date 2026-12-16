import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/circuit_load_math.dart';
import 'package:pipe_and_wire_clean/saved_circuit.dart';
import 'package:pipe_and_wire_clean/load_calculator2.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  SavedCircuit example({bool mixed = true, String breaker = '20A'}) => SavedCircuit(
        id: mixed ? 'room201-mixed' : 'room201-repeating',
        name: 'Room 201 lighting',
        breaker: breaker,
        voltage: '277V',
        mixed: mixed,
        loads: [
          const CircuitLoadEntry(
              name: 'Fixtures',
              value: 0.123456789,
              enteredWatts: false,
              powerFactor: 0.87,
              quantity: 17,
              continuous: true),
          if (mixed)
            const CircuitLoadEntry(
                name: 'Sign',
                value: 31.23456789,
                enteredWatts: true,
                powerFactor: 0.94,
                quantity: 2,
                continuous: false),
        ],
      );

  test('disk round trip preserves inputs and sizing results at full precision',
      () async {
    final original = example();
    await SavedCircuitStore().write([original, example(mixed: false)]);
    final reopened = (await SavedCircuitStore().read()).first;
    expect(reopened.toJson(), original.toJson());
    final before = MixedCircuitSummary(
        loads: original.loads, voltage: 277, breakerAmps: 20);
    final after = MixedCircuitSummary(
        loads: reopened.loads, voltage: 277, breakerAmps: 20);
    expect(after.totalAmps, before.totalAmps);
    expect(after.totalWatts, before.totalWatts);
    expect(after.sizingAmps, before.sizingAmps);
  });

  test('invalid or unsupported saved data is retained and rejected', () async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode({'version': 9, 'circuits': []});
    await prefs.setString(SavedCircuitStore.key, raw);
    await expectLater(SavedCircuitStore().read(), throwsFormatException);
    expect(prefs.getString(SavedCircuitStore.key), raw);
    final invalid = example().toJson();
    (invalid['loads'] as List).first['quantity'] = 0;
    expect(() => SavedCircuit.fromJson(invalid), throwsArgumentError);
  });

  testWidgets('Saved Circuits reopens and updates a 100 A circuit from results',
      (tester) async {
    await SavedCircuitStore().write([example(breaker: '100A')]);
    tester.view.physicalSize = const Size(440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: LoadCalculator2()));
    await tester.tap(find.text('SAVED CIRCUITS').hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Room 201 lighting'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('UPDATE SAVED CIRCUIT').hitTestable(), findsOneWidget);
    expect(find.text('Room 201 lighting').hitTestable(), findsOneWidget);
    await tester.tap(find.text('UPDATE SAVED CIRCUIT').hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.enterText(
        find.descendant(
            of: find.byType(AlertDialog), matching: find.byType(TextField)),
        'Room 202 lighting');
    await tester.tap(find.text('Update'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 350));
    final updated = await SavedCircuitStore().read();
    expect(updated, hasLength(1));
    expect(updated.single.id, example().id);
    expect(updated.single.name, 'Room 202 lighting');
    expect(updated.single.breaker, '100A');
    expect(updated.single.loads.first.value, example().loads.first.value);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/dwelling_motor_math.dart';
import 'package:pipe_and_wire_clean/dwelling_load_screen.dart';
import 'package:pipe_and_wire_clean/job_input_field.dart';

void main() {
  test('extra allowance is 25%, not a second copy of the motor base', () {
    final motor = DwellingMotorAllowance(amps: 40, volts: 240);
    expect(motor.baseVa, 9600);
    expect(motor.additionalVa, 2400);
    expect(motor.totalVa, 12000);
    expect(DwellingMotorAllowance(amps: 2.5, volts: 120).additionalVa, 75);
    for (final amps in [0.0, -1.0, double.nan, double.infinity, 1e308]) {
      expect(() => DwellingMotorAllowance(amps: amps, volts: 240),
          throwsArgumentError);
    }
    expect(
        () => DwellingMotorAllowance(amps: 10, volts: 0), throwsArgumentError);
  });
  testWidgets(
      'motor preview saves and stays separate from the worksheet subtotal',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'dwelling_general_2023_v1':
          '{"version":5,"area":"1500","small":"2","laundry":"1","practice":false,"appliances":[],"dryers":[],"cooking":[],"hvac":[],"noncoincident":false}'
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Future<void> tap(String label) async {
      await tester.scrollUntilVisible(find.text(label), 250,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    await tap('6. LARGEST MOTOR CHECK');
    await tap('Enter actual motor ratings');
    for (final pair in [
      ('Motor / equipment name', 'Compressor'),
      ('Motor / compressor amps (A)', '40'),
      ('Motor voltage (V)', '240')
    ]) {
      tester
          .widgetList<JobInputField>(find.byType(JobInputField))
          .firstWhere((f) => f.decoration.labelText == pair.$1)
          .controller
          .text = pair.$2;
    }
    await tester.pumpAndSettle();
    expect(find.text('2400 VA'), findsOneWidget);
    await tap('REVIEW WORKSHEET');
    expect(find.textContaining('Add the motor being entered'), findsOneWidget);
    await tap('SAVE PROGRESS');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('dwelling_general_2023_v1'),
        contains('"name":"Compressor"'));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    await tap('6. LARGEST MOTOR CHECK');
    await tap('Enter actual motor ratings');
    expect(find.text('Compressor'), findsOneWidget);
    expect(find.text('2400 VA'), findsOneWidget);
    await tap('REVIEW WORKSHEET');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('NEXT: FIXED APPLIANCES'), findsNothing);
    await tap('1. GENERAL LOAD INPUTS');
    expect(find.text('1500'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

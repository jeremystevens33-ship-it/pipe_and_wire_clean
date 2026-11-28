import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:pipe_and_wire_clean/dwelling_load_math.dart';
import 'package:pipe_and_wire_clean/job_input_field.dart';

// Fixtures explicitly supply voltage, as the equipment form now requires it.
Future<void> saveAppliance(WidgetTester tester) async {
  final voltage = tester
      .widgetList<JobInputField>(find.byType(JobInputField))
      .firstWhere(
          (f) => f.decoration.labelText == 'Nameplate volts (single phase)');
  if (voltage.controller.text.isEmpty) voltage.controller.text = '240';
  await tester.pump();
  final connections =
      tester.widgetList<DropdownButtonFormField<EquipmentNeutral>>(
          find.byType(DropdownButtonFormField<EquipmentNeutral>));
  if (connections.isNotEmpty) {
    connections.first.onChanged!(EquipmentNeutral.none);
    await tester.pump();
  }
  await tester.tap(find.text('SAVE APPLIANCE'));
  await tester.pumpAndSettle();
}

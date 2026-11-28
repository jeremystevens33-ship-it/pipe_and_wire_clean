import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/dwelling_load_screen.dart';
import 'package:pipe_and_wire_clean/dwelling_load_math.dart';
import 'package:pipe_and_wire_clean/job_input_field.dart';
import 'package:pipe_and_wire_clean/panel_schedule_screen.dart';

void main() {
  testWidgets(
      'Save Appliance persists voltage through restart and direct panel access without Save Progress',
      (t) async {
    SharedPreferences.setMockInitialValues({
      'dwelling_general_2023_v1':
          '{"version":1,"area":"2500","small":"2","laundry":"1","practice":false}'
    });
    t.view.physicalSize = const Size(390, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await t.pumpAndSettle();
    Future<void> tap(String label) async {
      await t.scrollUntilVisible(find.text(label), 250,
          scrollable: find.byType(Scrollable).first);
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(label));
      await t.pumpAndSettle();
      await t.tap(find.text(label));
      await t.pumpAndSettle();
    }

    Future<void> save(String value, String volts, ApplianceRatingBasis basis,
        {EquipmentNeutral neutral = EquipmentNeutral.none}) async {
      final label = switch (basis) {
        ApplianceRatingBasis.va => 'VA',
        ApplianceRatingBasis.watts => 'Watts',
        ApplianceRatingBasis.kilowatts => 'kW',
        ApplianceRatingBasis.kva => 'kVA',
        ApplianceRatingBasis.amps => 'Amps + volts',
      };
      t
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label))
          .onSelected!(true);
      await t.pumpAndSettle();
      final fields =
          t.widgetList<JobInputField>(find.byType(JobInputField)).toList();
      fields[1].controller.text = value;
      fields
          .firstWhere(
              (f) => f.decoration.labelText == 'Nameplate volts (single phase)')
          .controller
          .text = volts;
      await t.pumpAndSettle();
      final wiring = t.widgetList<DropdownButtonFormField<EquipmentNeutral>>(
          find.byType(DropdownButtonFormField<EquipmentNeutral>));
      if (wiring.isNotEmpty) {
        wiring.first.onChanged!(neutral);
        await t.pumpAndSettle();
      }
      await t.tap(find.text('SAVE APPLIANCE'));
      await t.pumpAndSettle();
    }

    await tap('2. FIXED APPLIANCES');
    await tap('Dishwasher');
    await save('1200', '120', ApplianceRatingBasis.va);
    await tap('Built-in microwave');
    await save('1500', '120', ApplianceRatingBasis.watts);
    await tap('Electric tank water heater');
    await save('4.5', '240', ApplianceRatingBasis.kilowatts);
    await tap('3. ELECTRIC CLOTHES DRYERS');
    await tap('ADD ELECTRIC DRYER');
    t
        .widgetList<JobInputField>(find.byType(JobInputField))
        .first
        .controller
        .text = 'Electric dryer';
    await save('5', '240', ApplianceRatingBasis.kilowatts,
        neutral: EquipmentNeutral.mixed);
    await tap('4. RANGES, OVENS & COOKTOPS');
    await tap('ADD ELECTRIC RANGE');
    await save('12', '240', ApplianceRatingBasis.kilowatts,
        neutral: EquipmentNeutral.mixed);
    final prefs = await SharedPreferences.getInstance();
    final saved =
        jsonDecode(prefs.getString('dwelling_general_2023_v1')!) as Map;
    expect((saved['appliances'] as List).map((e) => e['nameplate']['volts']),
        [120, 120, 240]);
    expect(saved['dryers'][0]['nameplate']['volts'], 240);
    expect(saved['cooking'][0]['load']['nameplate']['volts'], 240);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await t.pumpAndSettle();
    await tap('2. FIXED APPLIANCES');
    await t.ensureVisible(find.byTooltip('Edit Built-in microwave'));
    await t.tap(find.byTooltip('Edit Built-in microwave'));
    await t.pumpAndSettle();
    expect(
        t
            .widgetList<JobInputField>(find.byType(JobInputField))
            .firstWhere((f) =>
                f.decoration.labelText == 'Nameplate volts (single phase)')
            .controller
            .text,
        '120.0');
    await t.tap(find.text('CANCEL'));
    await t.pumpAndSettle();
    await tap('10. PANEL SCHEDULE');
    expect(find.byType(PanelScheduleScreen), findsOneWidget);
    final panel =
        jsonDecode(prefs.getString('dwelling_panel_schedule_v1')!) as Map;
    final circuits = panel['circuits'] as List;
    expect(circuits.every((c) => c['slot'] != null), isTrue);
    expect(circuits.firstWhere((c) => c['id'] == 'fixed-0')['voltage'], 120);
    expect(circuits.firstWhere((c) => c['id'] == 'fixed-1')['voltage'], 120);
    expect(circuits.firstWhere((c) => c['id'] == 'fixed-2')['voltage'], 240);
    expect(circuits.firstWhere((c) => c['id'] == 'dryer-0')['voltage'], 240);
    expect(circuits.firstWhere((c) => c['id'] == 'cooking-0')['voltage'], 240);
    expect(t.takeException(), isNull);
  });
}

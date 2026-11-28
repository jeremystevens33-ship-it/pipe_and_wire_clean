import 'package:flutter/material.dart';
import 'dwelling_test_input.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/dwelling_cooking_math.dart';
import 'package:pipe_and_wire_clean/dwelling_load_math.dart';
import 'package:pipe_and_wire_clean/dwelling_load_screen.dart';
import 'package:pipe_and_wire_clean/job_input_field.dart';

void main() {
  DwellingCookingAppliance appliance(double kw,
          {CookingEquipmentKind kind = CookingEquipmentKind.range,
          int quantity = 1}) =>
      DwellingCookingAppliance(
          kind: kind,
          load: DwellingAppliance(
              name: kind.label, unitVa: kw * 1000, quantity: quantity));
  double demand(List<DwellingCookingAppliance> entries) =>
      DwellingCookingLoad2023(entries).demandVa;

  test('Column C and range increases use major fractions at .5 kW', () {
    expect(demand([appliance(12)]), 8000);
    expect(demand([appliance(16)]), closeTo(9600, 1e-8));
    expect(demand([appliance(12.49)]), 8000);
    expect(demand([appliance(12.5)]), 8400);
    expect(demand([appliance(27)]), 14000);
    expect(demand([appliance(16, quantity: 2)]), 13200);
    expect(demand([appliance(10), appliance(16)]), closeTo(12100, 1e-8));
    expect(DwellingCookingLoad2023.columnCKw(25), 40);
    expect(DwellingCookingLoad2023.columnCKw(26), 41);
    expect(DwellingCookingLoad2023.columnCKw(30), 45);
    expect(DwellingCookingLoad2023.columnCKw(31), 48.25);
  });
  test('Note 3 applies correct rating bands and separate A/B group counts', () {
    expect(demand([appliance(6, kind: CookingEquipmentKind.wallOven)]), 4800);
    expect(demand([appliance(2, quantity: 3)]), 4200);
    expect(demand([appliance(6, quantity: 3)]), 9900);
    expect(
        demand(
            [appliance(2), appliance(6, kind: CookingEquipmentKind.wallOven)]),
        6400);
    expect(demand([appliance(3.5, quantity: 2)]), 4550); // B, not A
    expect(demand([appliance(8.75)]), 7000);
    expect(demand([appliance(8.751)]), 8000);
    expect(demand([appliance(1.75)]), 1750);
    expect(demand([appliance(1.75), appliance(12)]), 9750);
    expect(
        demand(
            [appliance(12), appliance(6, kind: CookingEquipmentKind.wallOven)]),
        11000);
  });
  test(
      'unhandled large combinations retain full nameplate, not an invented demand',
      () {
    for (final entries in [
      [appliance(28)],
      [appliance(16, kind: CookingEquipmentKind.cooktop)],
      [appliance(16), appliance(6, kind: CookingEquipmentKind.wallOven)],
    ]) {
      final result = DwellingCookingLoad2023(entries);
      expect(result.usesFullNameplateFallback, isTrue);
      expect(result.demandVa, result.connectedVa);
      expect(result.method, contains('100% nameplate'));
    }
    expect(demand([]), 0);
  });
  test('cooking entry keeps equipment type and original kW rating', () {
    final rating =
        ApplianceNameplate(basis: ApplianceRatingBasis.kilowatts, value: 12);
    final entry = DwellingCookingAppliance(
        kind: CookingEquipmentKind.range,
        load: DwellingAppliance(
            name: 'Kitchen range',
            unitVa: rating.va,
            nameplate: rating,
            assumed: true));
    final restored = DwellingCookingAppliance.fromJson(entry.toJson());
    expect(restored.kind, CookingEquipmentKind.range);
    expect(restored.load.nameplate!.value, 12);
    expect(restored.load.assumed, isTrue);
    expect(restored.load.nameplate!.usesWorksheetAssumption, isTrue);
  });
  testWidgets(
      'range entry joins worksheet and survives v3 draft upgrade/reopen',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'dwelling_general_2023_v1':
          '{"version":3,"area":"1500","small":"2","laundry":"1","practice":false,"appliances":[],"dryers":[]}'
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
        find.text('4. RANGES, OVENS & COOKTOPS'), 250,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('4. RANGES, OVENS & COOKTOPS'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('ADD ELECTRIC RANGE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ADD ELECTRIC RANGE'));
    await tester.pumpAndSettle();
    expect(find.text('Qualifies for the 220.53 group'), findsNothing);
    final field = tester
        .widgetList<JobInputField>(find.byType(JobInputField))
        .firstWhere(
            (f) => f.decoration.labelText == 'Electrical input kilowatts (kW)');
    expect(field.controller.text, isEmpty);
    field.controller.text = '12';
    await saveAppliance(tester);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('REVIEW WORKSHEET'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('REVIEW WORKSHEET'));
    await tester.pumpAndSettle();
    expect(find.text('13100 VA'), findsOneWidget);
    expect(find.text('Table 220.55 • Column C'), findsOneWidget);
    expect(find.textContaining('The NEC allows a cooking demand allowance'),
        findsOneWidget);
    expect(find.text('Less: cooking demand allowance'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('SAVE PROGRESS'), 250,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('SAVE PROGRESS'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('dwelling_general_2023_v1'),
        contains('"kind":"range"'));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
        find.text('4. RANGES, OVENS & COOKTOPS'), 250,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('4. RANGES, OVENS & COOKTOPS'));
    await tester.pumpAndSettle();
    expect(find.text('Electric range'), findsOneWidget);
    await tester.ensureVisible(find.text('REVIEW WORKSHEET'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('REVIEW WORKSHEET'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('1. GENERAL LOAD INPUTS'));
    await tester.tap(find.text('1. GENERAL LOAD INPUTS'));
    await tester.pumpAndSettle();
    expect(find.text('1500'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

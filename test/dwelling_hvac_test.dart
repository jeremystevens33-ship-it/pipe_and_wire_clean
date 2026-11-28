import 'package:flutter/material.dart';
import 'dwelling_test_input.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/dwelling_hvac_math.dart';
import 'package:pipe_and_wire_clean/dwelling_load_math.dart';
import 'package:pipe_and_wire_clean/dwelling_load_screen.dart';
import 'package:pipe_and_wire_clean/job_input_field.dart';

void main() {
  testWidgets(
      'central system offers backup heat after saving one complete unit',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'dwelling_general_2023_v1':
          '{"version":1,"area":"2500","small":"2","laundry":"1","practice":false}'
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Future<void> tap(String label) async {
      final target = find.text(label);
      await tester.ensureVisible(target.first);
      await tester.pumpAndSettle();
      await tester.tap(target.first);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    await tap('5. HEATING & AIR CONDITIONING');
    expect(find.text('ADD BACKUP HEAT'), findsNothing);
    expect(find.text('ADD ELECTRIC SPACE HEAT'), findsNothing);
    await tap('CENTRAL HEATING & COOLING');
    expect(find.text('Central heating & cooling'), findsOneWidget);
    expect(find.textContaining('One system heats and cools.'), findsOneWidget);
    final va = tester
        .widgetList<JobInputField>(find.byType(JobInputField))
        .firstWhere((f) =>
            f.decoration.labelText == 'Nameplate load per appliance (VA)');
    va.controller.text = '6532';
    final fields = tester.widgetList<JobInputField>(find.byType(JobInputField));
    fields
        .firstWhere(
            (f) => f.decoration.labelText == 'Nameplate volts (single phase)')
        .controller
        .text = '230';
    fields
        .firstWhere(
            (f) => f.decoration.labelText == 'Compressor current (RLA amps)')
        .controller
        .text = '21.2';
    await saveAppliance(tester);
    expect(find.text('Heat pump'), findsOneWidget);
    expect(find.text('ADD BACKUP HEAT'), findsOneWidget);
    await tap('ADD BACKUP HEAT');
    expect(find.textContaining('They can run with the heat pump.'),
        findsOneWidget);
    final kw = tester
        .widgetList<JobInputField>(find.byType(JobInputField))
        .firstWhere(
            (f) => f.decoration.labelText == 'Electrical input kilowatts (kW)');
    kw.controller.text = '14.25';
    await saveAppliance(tester);
    expect(find.text('Backup electric heat / heat strips'), findsOneWidget);
    await tap('6. LARGEST MOTOR CHECK');
    expect(find.text('Heat pump compressor'), findsOneWidget);
    expect(find.textContaining('Motor check complete.'), findsOneWidget);
    expect(find.text('1. Which equipment contains this motor?'), findsNothing);
    await tap('SAVE PROGRESS');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    await tap('6. LARGEST MOTOR CHECK');
    expect(find.text('Heat pump compressor'), findsOneWidget);
    expect(find.textContaining('Motor check complete.'), findsOneWidget);
    await tap('5. HEATING & AIR CONDITIONING');
    await tap('Heat pump');
    final savedFields =
        tester.widgetList<JobInputField>(find.byType(JobInputField));
    expect(
        savedFields
            .firstWhere((f) =>
                f.decoration.labelText == 'Compressor current (RLA amps)')
            .controller
            .text,
        '21.2');
    expect(
        savedFields
            .firstWhere((f) =>
                f.decoration.labelText == 'Nameplate volts (single phase)')
            .controller
            .text,
        '230.0');
    await tap('CANCEL');
    expect(tester.takeException(), isNull);
  });
  DwellingHvacEntry entry(HvacEquipmentKind kind, double va, {HvacUse? use}) =>
      DwellingHvacEntry(
          kind: kind,
          use: use ?? kind.defaultUse,
          load: DwellingAppliance(name: kind.label, unitVa: va));

  test('default counts all loads; confirmed comparison counts shared load once',
      () {
    final entries = [
      entry(HvacEquipmentKind.electricHeat, 5000),
      entry(HvacEquipmentKind.airConditioner, 4000),
      entry(HvacEquipmentKind.blower, 500),
    ];
    expect(DwellingHvacBase2023(entries).baseVa, 9500);
    final modes = DwellingHvacBase2023(entries, noncoincidentConfirmed: true);
    expect(modes.heatingScenarioVa, 5500);
    expect(modes.coolingScenarioVa, 4500);
    expect(modes.baseVa, 5500);
    expect(modes.motorReviewPending, isTrue);
    expect(DwellingHvacBase2023([]).baseVa, 0);
  });

  test('heat pump stays with auxiliary heat in heating mode', () {
    final modes = DwellingHvacBase2023([
      entry(HvacEquipmentKind.heatPump, 3600),
      entry(HvacEquipmentKind.auxiliaryHeat, 10000),
      entry(HvacEquipmentKind.blower, 500),
    ], noncoincidentConfirmed: true);
    expect(modes.heatingScenarioVa, 14100);
    expect(modes.coolingScenarioVa, 4100);
    expect(modes.baseVa, 14100);
    expect(
        DwellingHvacBase2023([
          entry(HvacEquipmentKind.electricHeat, 5000),
        ]).motorReviewPending,
        isFalse);
  });

  test('overflow is rejected; JSON retains input and mode provenance', () {
    expect(
        () => DwellingHvacBase2023([
              entry(HvacEquipmentKind.electricHeat, 1e308),
              entry(HvacEquipmentKind.airConditioner, 1e308),
            ]),
        throwsArgumentError);
    final rating =
        ApplianceNameplate(basis: ApplianceRatingBasis.kilowatts, value: 5);
    final original = DwellingHvacEntry(
        kind: HvacEquipmentKind.auxiliaryHeat,
        use: HvacUse.both,
        load: DwellingAppliance(
            name: 'Strip heat',
            unitVa: rating.va,
            nameplate: rating,
            assumed: true));
    final restored = DwellingHvacEntry.fromJson(original.toJson());
    expect(restored.kind, original.kind);
    expect(restored.use, HvacUse.both);
    expect(restored.load.nameplate!.value, 5);
    expect(restored.load.nameplate!.usesWorksheetAssumption, isTrue);
    expect(restored.load.assumed, isTrue);
  });

  testWidgets('HVAC entry, mode comparison and saved v4 draft migration',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'dwelling_general_2023_v1':
          '{"version":4,"area":"1500","small":"2","laundry":"1","practice":false,"appliances":[],"dryers":[],"cooking":[]}'
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Future<void> tapVisible(String text) async {
      await tester.scrollUntilVisible(find.text(text), 250,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.text(text));
      await tester.pumpAndSettle();
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    await tapVisible('5. HEATING & AIR CONDITIONING');
    await tapVisible('Other heating or a separate fan');
    await tapVisible('ADD ELECTRIC SPACE HEAT');
    final watts = tester
        .widgetList<JobInputField>(find.byType(JobInputField))
        .firstWhere(
            (f) => f.decoration.labelText == 'Electrical input kilowatts (kW)');
    expect(watts.controller.text, isEmpty);
    watts.controller.text = '5';
    await saveAppliance(tester);
    await tester.pumpAndSettle();
    await tapVisible('ADD AIR CONDITIONER');
    final va = tester
        .widgetList<JobInputField>(find.byType(JobInputField))
        .firstWhere((f) =>
            f.decoration.labelText == 'Nameplate load per appliance (VA)');
    va.controller.text = '2400';
    await saveAppliance(tester);
    await tester.pumpAndSettle();
    await tapVisible('Heating / cooling setup');
    expect(find.text('Heating and cooling run separately'), findsOneWidget);
    await tapVisible('REVIEW WORKSHEET');
    expect(find.text('10100 VA'), findsOneWidget);
    await tapVisible('SAVE PROGRESS');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('dwelling_general_2023_v1'),
        contains('"noncoincident":true'));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    await tapVisible('5. HEATING & AIR CONDITIONING');
    expect(find.text('Electric space heat'), findsOneWidget);
    expect(find.text('Air conditioner'), findsOneWidget);
    await tapVisible('REVIEW WORKSHEET');
    expect(find.text('10100 VA'), findsOneWidget);
    expect(
        find.textContaining('Motor ratings are still missing'), findsOneWidget);
    expect(find.text('FINISH MOTOR CHECK'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tapVisible('1. GENERAL LOAD INPUTS');
    expect(find.text('1500'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

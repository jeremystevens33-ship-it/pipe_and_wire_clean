import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/dwelling_service_math.dart';
import 'package:pipe_and_wire_clean/dwelling_load_math.dart';
import 'package:pipe_and_wire_clean/dwelling_hvac_math.dart';
import 'package:pipe_and_wire_clean/dwelling_load_screen.dart';
import 'package:pipe_and_wire_clean/job_input_field.dart';
import 'package:pipe_and_wire_clean/dwelling_neutral_math.dart';
import 'package:pipe_and_wire_clean/dwelling_design_math.dart';

void main() {
  DwellingHvacEntry load(HvacEquipmentKind kind, double va) =>
      DwellingHvacEntry(
          kind: kind,
          use: kind.defaultUse,
          load: DwellingAppliance(name: kind.label, unitVa: va));
  DwellingMotorInMode motor(double va, HvacUse use) =>
      DwellingMotorInMode(va: va, use: use);
  test(
      'Smith-house example retains precision through the motor and service result',
      () {
    final result = DwellingServiceDemand2023(
        commonVa: 7278.75 + 6531 + 5000 + 8000,
        hvac: DwellingHvacBase2023([
          load(HvacEquipmentKind.electricHeat, 3500),
          load(HvacEquipmentKind.airConditioner, 9600)
        ], noncoincidentConfirmed: true),
        motors: [motor(9600, HvacUse.cooling)]);
    expect(result.heatingWithMotorVa, 3500);
    expect(result.coolingWithMotorVa, 12000);
    expect(result.motorAndComparisonAdjustmentVa, 2400);
    expect(result.demandVa, 38809.75);
    expect(result.equivalentAmps240, closeTo(161.7072916667, 1e-8));
    expect(result.loadBasedServiceRating, 175);
  });
  test(
      'compare after the motor allowance; excluded cooling is not added to heat',
      () {
    final hvac = DwellingHvacBase2023([
      load(HvacEquipmentKind.electricHeat, 11000),
      load(HvacEquipmentKind.airConditioner, 9600),
      load(HvacEquipmentKind.blower, 500)
    ], noncoincidentConfirmed: true);
    final result =
        DwellingServiceDemand2023(commonVa: 2000, hvac: hvac, motors: [
      motor(9600, HvacUse.cooling),
      motor(500, HvacUse.both),
      motor(1000, HvacUse.both)
    ]);
    expect(result.heatingWithMotorVa, 11750);
    expect(result.coolingWithMotorVa, 12500);
    expect(result.demandVa, 14500); // cooling wins AFTER allowances
    final heatWins = DwellingServiceDemand2023(
        commonVa: 0,
        hvac: DwellingHvacBase2023([
          load(HvacEquipmentKind.electricHeat, 15000),
          load(HvacEquipmentKind.airConditioner, 9600)
        ], noncoincidentConfirmed: true),
        motors: [motor(9600, HvacUse.cooling)]);
    expect(heatWins.demandVa, 15000);
  });
  test('simultaneous loads add one largest-motor increment, not one per motor',
      () {
    final result = DwellingServiceDemand2023(
        commonVa: 2000,
        otherDemandVa: 7200,
        hvac: DwellingHvacBase2023([
          load(HvacEquipmentKind.heatPump, 3600),
          load(HvacEquipmentKind.auxiliaryHeat, 10000),
          load(HvacEquipmentKind.blower, 500)
        ]),
        motors: [
          motor(3600, HvacUse.both),
          motor(500, HvacUse.both),
          motor(1000, HvacUse.both)
        ]);
    expect(result.demandVa, 24200);
    expect(result.motorAndComparisonAdjustmentVa, 900);
  });
  test(
      'service-rating boundaries do not round down; minimum and >400 A are explicit',
      () {
    DwellingServiceDemand2023 result(double va) => DwellingServiceDemand2023(
        commonVa: va, hvac: DwellingHvacBase2023([]), motors: []);
    expect(result(1).loadBasedServiceRating, 100);
    expect(result(24000).loadBasedServiceRating, 100);
    expect(result(24000.01).loadBasedServiceRating, 110);
    expect(result(26400).loadBasedServiceRating, 110);
    expect(result(26400.01).loadBasedServiceRating, 125);
    expect(result(48000).loadBasedServiceRating, 200);
    expect(result(48000.01).loadBasedServiceRating, 225);
    expect(result(96000).loadBasedServiceRating, 400);
    expect(result(96000.01).loadBasedServiceRating, isNull);
    for (final va in [-1.0, double.nan, double.infinity]) {
      expect(() => result(va), throwsArgumentError);
    }
    expect(
        () => DwellingServiceDemand2023(
            commonVa: 1e308,
            otherDemandVa: 1e308,
            hvac: DwellingHvacBase2023([]),
            motors: []),
        throwsArgumentError);
  });
  test(
      'smaller noncoincident complete A/C load has a disclosed comparison floor',
      () {
    final result = DwellingServiceDemand2023(
        commonVa: 0,
        hvac: DwellingHvacBase2023([
          load(HvacEquipmentKind.electricHeat, 11800),
          load(HvacEquipmentKind.airConditioner, 10000)
        ], noncoincidentConfirmed: true),
        motors: [motor(8000, HvacUse.cooling)]);
    expect(result.coolingWithMotorVa, 12500);
    expect(result.usesCompleteAcComparisonFloor, isTrue);
    expect(result.demandVa, 12500);
  });
  test('motor source metadata round-trips and invalid component ratings fail',
      () {
    final component = DwellingMotorComponent(
        name: 'Compressor',
        sourceKey: 'source',
        amps: 40,
        volts: 240,
        currentBasis: 'Compressor current selected under Article 440',
        assumed: true);
    final restored = DwellingMotorComponent.fromJson(component.toJson());
    expect(restored.va, 9600);
    expect(restored.sourceKey, 'source');
    expect(restored.assumed, isTrue);
    expect(() => DwellingMotorInMode(va: double.nan, use: HvacUse.both),
        throwsArgumentError);
    expect(
        () => DwellingMotorComponent(
            name: '',
            sourceKey: 'source',
            amps: 40,
            volts: 240,
            currentBasis: component.currentBasis),
        throwsArgumentError);
  });
  testWidgets(
      'linked motor produces results, review persists, and edited source blocks stale results',
      (tester) async {
    final ac = load(HvacEquipmentKind.airConditioner, 9600);
    SharedPreferences.setMockInitialValues({
      'dwelling_general_2023_v1': jsonEncode({
        'version': 5,
        'area': '1500',
        'small': '2',
        'laundry': '1',
        'practice': false,
        'appliances': [],
        'dryers': [],
        'cooking': [],
        'hvac': [ac.toJson()],
        'noncoincident': true
      })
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
    await tap('8. RESULTS');
    expect(
        find.textContaining('identify its largest individual'), findsOneWidget);
    expect(find.text('LOAD-BASED SERVICE RATING'), findsNothing);
    await tap('OPEN MOTOR CHECK');
    await tap('Enter actual motor ratings');
    await tap('HVAC: Air conditioner');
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
    await tap('This motor is part of the equipment selected above');
    await tap('SAVE MOTOR');
    await tap('8. RESULTS');
    expect(find.text('17100 VA'), findsOneWidget);
    expect(find.text('71.25 A'), findsOneWidget);
    await tap('Load and motor review complete');
    expect(find.text('100 A'), findsOneWidget);
    await tap('SIZE BREAKER & WIRES');
    expect(find.text('PROPOSED MAIN BREAKER'), findsOneWidget);
    expect(find.text('2 connection choices needed'), findsNothing);
    expect(find.textContaining('Missing equipment connection details'),
        findsOneWidget);
    expect(
        tester
            .widget<CheckboxListTile>(find.widgetWithText(
                CheckboxListTile, 'Installation conditions checked'))
            .onChanged,
        isNull);
    await tap('Sizing options');
    await tap('Advanced connection overrides');
    expect(find.text('1 connection choice needed'), findsOneWidget);
    expect(
        tester
            .widget<CheckboxListTile>(find.widgetWithText(
                CheckboxListTile, 'Installation conditions checked'))
            .onChanged,
        isNull);
    final connections = tester
        .widgetList<DropdownButtonFormField<NeutralConnection>>(
            find.byType(DropdownButtonFormField<NeutralConnection>))
        .toList();
    connections[0].onChanged!(NeutralConnection.distributed);
    await tester.pumpAndSettle();
    connections[1].onChanged!(NeutralConnection.lineToLine);
    await tester.pumpAndSettle();
    expect(find.textContaining('21.25 A calculated neutral'), findsOneWidget);
    await tap('Installation conditions checked');
    expect(find.text('SELECTED MAIN BREAKER'), findsOneWidget);
    await tap('SAVE PROGRESS');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    await tap('9. BREAKER & WIRE SIZES');
    expect(find.text('SELECTED MAIN BREAKER'), findsOneWidget);
    await tap('Sizing options');
    await tap('Advanced connection overrides');
    final general = tester.widget<DropdownButtonFormField<NeutralConnection>>(
        find.byType(DropdownButtonFormField<NeutralConnection>).first);
    general.onChanged!(NeutralConnection.line1);
    await tester.pumpAndSettle();
    expect(find.text('PROPOSED MAIN BREAKER'), findsOneWidget);
    general.onChanged!(NeutralConnection.distributed);
    await tester.pumpAndSettle();
    await tap('Installation conditions checked');
    expect(find.text('SELECTED MAIN BREAKER'), findsOneWidget);
    await tap('Dwelling wire allowance (NEC 310.12)');
    expect(find.text('PROPOSED MAIN BREAKER'), findsOneWidget);
    await tap('BACK TO RESULTS');
    expect(find.text('100 A'), findsOneWidget);
    // A changed source must never silently keep an old motor allowance/review.
    final prefs = await SharedPreferences.getInstance();
    final saved = jsonDecode(prefs.getString('dwelling_general_2023_v1')!)
        as Map<String, dynamic>;
    expect(saved['version'], 10);
    expect((saved['neutralConnections'] as Map).length, 2);
    // A v7 record must retain its motors and load review when upgraded.
    saved['version'] = 7;
    saved.remove('designOptions');
    saved.remove('designConfirmation');
    await prefs.setString('dwelling_general_2023_v1', jsonEncode(saved));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    await tap('8. RESULTS');
    expect(find.text('100 A'), findsOneWidget);
    saved['hvac'][0]['load']['va'] = 10000;
    await prefs.setString('dwelling_general_2023_v1', jsonEncode(saved));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    await tap('8. RESULTS');
    expect(find.textContaining('original load changed or was removed'),
        findsOneWidget);
    expect(find.text('15100 VA'), findsOneWidget);
    expect(find.text('RUNNING SUBTOTAL • MOTOR REVIEW INCOMPLETE'),
        findsOneWidget);
    expect(find.text('100 A'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'v8 sizing reopens as service-only and replaces manual neutral with load calculation',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'dwelling_general_2023_v1': jsonEncode({
        'version': 8,
        'area': '1500',
        'small': '2',
        'laundry': '1',
        'practice': false,
        'appliances': [],
        'dryers': [],
        'cooking': [],
        'hvac': [],
        'noncoincident': false,
        'motor': {
          'name': '',
          'amps': '',
          'volts': '',
          'source': dwellingMotorCurrentBases.first,
          'assumed': false
        },
        'motors': [],
        'otherDemand': '0',
        'otherNotes': '',
        'reviewFingerprint': null,
        'designOptions': const DwellingDesignOptions(
                path: DwellingWirePath.feeder,
                highestLeg: '160',
                neutralCurrent: '120')
            .toJson(),
        'designConfirmation': 'old-confirmation',
      })
    });
    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      await tester.scrollUntilVisible(find.text(label), 250,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await tap('9. BREAKER & WIRE SIZES');
    expect(find.text('1 connection choice needed'), findsNothing);
    expect(find.text('100 A'), findsOneWidget);
    expect(find.textContaining('21.25 A calculated neutral'), findsOneWidget);
    expect(find.text('1 connection choice needed'), findsNothing);
    expect(find.text('Conductors being sized'), findsNothing);
    expect(find.text('SELECTED MAIN BREAKER'), findsNothing);
    expect(find.textContaining('21.25 A calculated neutral'), findsOneWidget);
    expect(find.text('100 A'),
        findsOneWidget); // old manual 160 A no longer governs
    await tap('SAVE PROGRESS');
    final prefs = await SharedPreferences.getInstance();
    final saved =
        jsonDecode(prefs.getString('dwelling_general_2023_v1')!) as Map;
    expect(saved['version'], 10);
    expect(saved['designOptions']['path'], 'service');
    expect(saved['designOptions']['neutralCurrent'], '');
    expect(saved['designConfirmation'], isNull);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'practice adds linked examples once and results show numbers before motor review',
      (tester) async {
    final ac = load(HvacEquipmentKind.airConditioner, 9600);
    SharedPreferences.setMockInitialValues({
      'dwelling_general_2023_v1': jsonEncode({
        'version': 6,
        'area': '1500',
        'small': '2',
        'laundry': '1',
        'practice': true,
        'appliances': [],
        'dryers': [],
        'cooking': [],
        'hvac': [ac.toJson()],
        'noncoincident': true,
        'motor': {
          'name': 'Example compressor',
          'amps': '40',
          'volts': '240',
          'source': dwellingMotorCurrentBases.first,
          'included': false,
          'assumed': true
        }
      })
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Future<void> tap(String text) async {
      await tester.ensureVisible(find.text(text));
      await tester.pumpAndSettle();
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    await tap('8. RESULTS');
    expect(find.text('14700 VA'), findsOneWidget);
    expect(find.text('RUNNING SUBTOTAL • MOTOR REVIEW INCOMPLETE'),
        findsOneWidget);
    expect(find.text('Load and motor review complete'), findsNothing);
    await tap('OPEN MOTOR CHECK');
    await tap('Practice motor examples (optional)');
    await tap('ADD PRACTICE MOTOR EXAMPLES');
    expect(find.text('SAVE MOTOR'), findsNothing);
    expect(find.text('Practice motor • HVAC: Air conditioner'), findsOneWidget);
    await tap('ADD PRACTICE MOTOR EXAMPLES');
    expect(find.text('Practice motor • HVAC: Air conditioner'), findsOneWidget);
    await tap('8. RESULTS');
    expect(find.text('17100 VA'), findsOneWidget);
    expect(find.text('TOTAL CALCULATED DEMAND'), findsOneWidget);
    expect(find.text('PRACTICE / ASSUMED INPUTS'), findsOneWidget);
    await tap('SAVE PROGRESS');
    final prefs = await SharedPreferences.getInstance();
    final saved =
        jsonDecode(prefs.getString('dwelling_general_2023_v1')!) as Map;
    expect((saved['motors'] as List).length, 1);
    expect(saved['motors'][0]['assumed'], isTrue);
    expect(saved['motors'][0]['currentBasis'], dwellingMotorCurrentBases.last);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    await tap('8. RESULTS');
    expect(find.text('17100 VA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Back closes an input section before leaving the dwelling screen',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                            builder: (_) => const DwellingLoadScreen())),
                    child: const Text('Mode screen'))))));
    await tester.tap(find.text('Mode screen'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('2. FIXED APPLIANCES'));
    await tester.tap(find.text('2. FIXED APPLIANCES'));
    await tester.pumpAndSettle();
    expect(find.text('ADD APPLIANCE'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(DwellingLoadScreen), findsOneWidget);
    expect(find.text('ADD APPLIANCE'), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Mode screen'), findsOneWidget);
    expect(find.byType(DwellingLoadScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'optional-equipment labels clear the dropdown header at large text size',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'dwelling_general_2023_v1':
          '{"version":5,"area":"1500","small":"2","laundry":"1","practice":false,"appliances":[],"dryers":[],"cooking":[],"hvac":[],"noncoincident":false}'
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!),
        home: const DwellingLoadScreen()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('8. RESULTS'));
    await tester.tap(find.text('8. RESULTS'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Other equipment (optional)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other equipment (optional)'));
    await tester.pumpAndSettle();
    final field = find.byWidgetPredicate((w) =>
        w is JobInputField &&
        w.decoration.labelText == 'Additional demand (VA)');
    expect(field, findsOneWidget);
    final headerBottom =
        tester.getBottomLeft(find.text('0 VA additional calculated demand')).dy;
    final labelTop = tester.getTopLeft(find.text('Additional demand (VA)')).dy;
    expect(labelTop - headerBottom, greaterThanOrEqualTo(16));
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    expect(field.hitTestable(), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(DwellingLoadScreen), findsOneWidget);
    expect(find.text('NEXT: FIXED APPLIANCES'), findsNothing);
    expect(find.text('Other equipment (optional)'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

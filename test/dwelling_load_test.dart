import 'package:flutter/material.dart';
import 'dwelling_test_input.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/dwelling_load_math.dart';
import 'package:pipe_and_wire_clean/dwelling_load_screen.dart';
import 'package:pipe_and_wire_clean/job_input_field.dart';
import 'package:pipe_and_wire_clean/dwelling_appliance_dialog.dart';
import 'package:pipe_and_wire_clean/dwelling_appliance_choices.dart';

void main() {
  testWidgets(
      'VA appliance requires voltage before saving and keeps its current',
      (tester) async {
    DwellingAppliance? saved;
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () async {
                      saved = await showDialog<DwellingAppliance>(
                          context: context,
                          builder: (_) => const DwellingApplianceDialog(
                              choice: DwellingApplianceChoice(
                                  'Built-in microwave', 1500)));
                    },
                    child: const Text('OPEN'))))));
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    final fields = tester.widgetList<JobInputField>(find.byType(JobInputField));
    fields
        .firstWhere((f) =>
            f.decoration.labelText == 'Nameplate load per appliance (VA)')
        .controller
        .text = '1500';
    await tester.tap(find.text('SAVE APPLIANCE'));
    await tester.pumpAndSettle();
    expect(saved, isNull);
    expect(find.text('Enter a positive rating'), findsOneWidget);
    fields
        .firstWhere(
            (f) => f.decoration.labelText == 'Nameplate volts (single phase)')
        .controller
        .text = '120';
    await tester.pumpAndSettle();
    expect(find.textContaining('12.5 A at 120 V'), findsOneWidget);
    await tester.tap(find.text('SAVE APPLIANCE'));
    await tester.pumpAndSettle();
    expect(saved!.nameplate!.volts, 120);
    expect(saved!.unitVa, 1500);
  });
  testWidgets('full-width Next buttons advance one dwelling stage at a time',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'dwelling_general_2023_v1':
          '{"version":1,"area":"1500","small":"2","laundry":"1","practice":false}'
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    const destinations = [
      'FIXED APPLIANCES',
      'ELECTRIC CLOTHES DRYERS',
      'RANGES, OVENS & COOKTOPS',
      'HEATING & AIR CONDITIONING',
      'MOTOR CHECK',
      'LOAD WORKSHEET'
    ];
    for (var i = 0; i < destinations.length; i++) {
      final next =
          find.widgetWithText(OutlinedButton, 'NEXT: ${destinations[i]}');
      final worksheet = find.widgetWithText(
          OutlinedButton, i == 0 ? 'VIEW WORKSHEET' : 'REVIEW WORKSHEET');
      expect(tester.getSize(next).width, greaterThan(350));
      expect(tester.getSize(next).width, tester.getSize(worksheet).width);
      await tester.scrollUntilVisible(next, 250,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(next);
      await tester.pumpAndSettle();
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(find.byKey(ValueKey('dwelling-section-$i')), findsNothing);
      expect(find.byKey(ValueKey('dwelling-section-${i + 1}')), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('electric dryer minimum is per unit and Table 220.54 applies separately',
      () {
    DwellingDryerLoad2023 group(int count, {double va = 4000}) =>
        DwellingDryerLoad2023([
          DwellingAppliance(name: 'Electric dryer', unitVa: va, quantity: count)
        ]);
    expect(group(1).connectedVa, 4000);
    expect(group(1).demandVa, 5000);
    expect(group(1, va: 6000).demandVa, 6000);
    expect(group(4).demandVa, 20000);
    expect(group(5).demandVa, 21250);
    for (final entry in {
      6: .75,
      7: .65,
      8: .60,
      9: .55,
      10: .50,
      11: .47,
      12: .46,
      23: .35,
      24: .345,
      42: .255,
      43: .25
    }.entries) {
      expect(group(entry.key).factor, closeTo(entry.value, 1e-10));
    }
    expect(DwellingDryerLoad2023([]).demandVa, 0);
    final mixed = DwellingDryerLoad2023([
      DwellingAppliance(name: 'Small', unitVa: 4000),
      DwellingAppliance(name: 'Large', unitVa: 6000)
    ]);
    expect(mixed.demandVa, 11000);
  });
  testWidgets('dryer stage floors demand, saves separately and opens NEC guide',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'dwelling_general_2023_v1':
          '{"version":2,"area":"1500","small":"2","laundry":"1","practice":false,"appliances":[]}'
    });
    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
        find.text('3. ELECTRIC CLOTHES DRYERS'), 250,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('3. ELECTRIC CLOTHES DRYERS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3. ELECTRIC CLOTHES DRYERS'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('ADD ELECTRIC DRYER'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('ADD ELECTRIC DRYER'));
    await tester.pumpAndSettle();
    expect(find.text('Qualifies for the 220.53 group'), findsNothing);
    await tester.tap(find.text('kW'));
    await tester.pumpAndSettle();
    tester
        .widgetList<JobInputField>(find.byType(JobInputField))
        .firstWhere(
            (f) => f.decoration.labelText == 'Electrical input kilowatts (kW)')
        .controller
        .text = '4';
    await saveAppliance(tester);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('REVIEW WORKSHEET'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('REVIEW WORKSHEET'));
    await tester.pumpAndSettle();
    expect(find.text('10100 VA'), findsOneWidget); // 5100 general + 5000 dryer
    await tester.scrollUntilVisible(find.text('SAVE PROGRESS'), 250,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('SAVE PROGRESS'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(
        prefs.getString('dwelling_general_2023_v1'), contains('"dryers":[{'));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
        find.text('3. ELECTRIC CLOTHES DRYERS'), 250,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('3. ELECTRIC CLOTHES DRYERS'));
    await tester.pumpAndSettle();
    expect(find.text('Electric clothes dryer'), findsOneWidget);
    await tester.tap(find.text('NEC'));
    await tester.pumpAndSettle();
    expect(find.text('How is a dwelling service load calculated?'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test('kW and kVA scale once and preserve original units', () {
    for (final basis in [
      ApplianceRatingBasis.kilowatts,
      ApplianceRatingBasis.kva
    ]) {
      final rating = ApplianceNameplate(basis: basis, value: 1.5);
      expect(rating.va, 1500);
      final reopened = DwellingAppliance.fromJson(DwellingAppliance(
              name: 'Example', unitVa: rating.va, nameplate: rating)
          .toJson());
      expect(reopened.nameplate!.basis, basis);
      expect(reopened.nameplate!.value, 1.5);
      expect(reopened.unitVa, 1500);
      expect(reopened.nameplate!.usesWorksheetAssumption,
          basis == ApplianceRatingBasis.kilowatts);
    }
    expect(
        ApplianceNameplate(
                basis: ApplianceRatingBasis.kilowatts,
                value: 1.5,
                powerFactor: .8)
            .va,
        1875);
    expect(
        () => ApplianceNameplate(
            basis: ApplianceRatingBasis.kilowatts, value: 1e308),
        throwsArgumentError);
  });
  testWidgets(
      'watts save with blank optional PF and retain the worksheet assumption',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    DwellingAppliance? saved;
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () async {
                      saved = await showDialog<DwellingAppliance>(
                          context: context,
                          builder: (_) => DwellingApplianceDialog(
                              existing: saved,
                              choice: dwellingApplianceChoices[3]));
                    },
                    child: const Text('OPEN'))))));
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Watts'));
    await tester.pumpAndSettle();
    tester
        .widgetList<JobInputField>(find.byType(JobInputField))
        .firstWhere((f) => f.decoration.labelText == 'Electrical input watts')
        .controller
        .text = '1450';
    await tester.pumpAndSettle();
    expect(find.text('Power factor (optional)'), findsOneWidget);
    expect(find.textContaining('Worksheet assumption: W = VA'), findsOneWidget);
    await saveAppliance(tester);
    await tester.pumpAndSettle();
    expect(saved!.unitVa, 1450);
    expect(saved!.nameplate!.powerFactor, isNull);
    expect(saved!.assumed,
        isFalse); // actual input; only the conversion is assumed
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Power factor (optional)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Power factor (optional)'));
    await tester.pumpAndSettle();
    final pf = tester
        .widgetList<JobInputField>(find.byType(JobInputField))
        .firstWhere((f) => f.decoration.labelText == 'Power factor');
    pf.controller.text = '0';
    await tester.pumpAndSettle();
    await saveAppliance(tester);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog),
        findsOneWidget); // invalid nonblank PF is not ignored
    pf.controller.text = '.8';
    await tester.pumpAndSettle();
    await saveAppliance(tester);
    await tester.pumpAndSettle();
    expect(saved!.unitVa, 1812.5);
    expect(saved!.nameplate!.usesWorksheetAssumption, isFalse);
    expect(tester.takeException(), isNull);
  });
  test('single-phase nameplate conversion, precision and invalid PF', () {
    final plate = ApplianceNameplate(
        basis: ApplianceRatingBasis.amps, value: 10, volts: 120);
    expect(plate.va, 1200);
    expect(
        ApplianceNameplate(
                basis: ApplianceRatingBasis.watts, value: 1200, powerFactor: .8)
            .va,
        1500);
    expect(
        ApplianceNameplate(basis: ApplianceRatingBasis.va, value: 1234.56789)
            .va,
        1234.56789);
    for (final pf in [0.0, -1.0, 1.1, double.nan, double.infinity]) {
      expect(
          () => ApplianceNameplate(
              basis: ApplianceRatingBasis.watts, value: 1200, powerFactor: pf),
          throwsArgumentError);
    }
    final assumed =
        ApplianceNameplate(basis: ApplianceRatingBasis.watts, value: 1450);
    expect(assumed.va, 1450);
    expect(assumed.usesWorksheetAssumption, isTrue);
    final stored = DwellingAppliance(
        name: 'Microwave', unitVa: assumed.va, nameplate: assumed);
    expect(
        DwellingAppliance.fromJson(stored.toJson())
            .nameplate!
            .usesWorksheetAssumption,
        isTrue);
    expect(
        () => ApplianceNameplate(basis: ApplianceRatingBasis.amps, value: 10),
        throwsArgumentError);
    expect(
        () => ApplianceNameplate(
            basis: ApplianceRatingBasis.amps, value: 1e308, volts: 240),
        throwsArgumentError);
    final entry = DwellingAppliance(
        name: 'Dishwasher', unitVa: plate.va, nameplate: plate);
    final reopened = DwellingAppliance.fromJson(entry.toJson());
    expect(reopened.nameplate!.basis, ApplianceRatingBasis.amps);
    expect(reopened.nameplate!.value, 10);
    expect(reopened.nameplate!.volts, 120);
    expect(reopened.unitVa, 1200);
  });
  testWidgets('amps entry converts and retains original nameplate for editing',
      (tester) async {
    DwellingAppliance? saved;
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () async {
                      saved = await showDialog<DwellingAppliance>(
                          context: context,
                          builder: (_) => DwellingApplianceDialog(
                              existing: saved,
                              choice: dwellingApplianceChoices[0]));
                    },
                    child: const Text('OPEN'))))));
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Amps + volts'));
    await tester.pumpAndSettle();
    final fields =
        tester.widgetList<JobInputField>(find.byType(JobInputField)).toList();
    fields
        .firstWhere(
            (f) => f.decoration.labelText == 'Total rated / operating amps')
        .controller
        .text = '10';
    fields
        .firstWhere(
            (f) => f.decoration.labelText == 'Nameplate volts (single phase)')
        .controller
        .text = '120';
    await tester.pumpAndSettle();
    expect(find.text('10 A × 120 V = 1200 VA per appliance'), findsOneWidget);
    await saveAppliance(tester);
    await tester.pumpAndSettle();
    expect(saved!.unitVa, 1200);
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    final editing =
        tester.widgetList<JobInputField>(find.byType(JobInputField)).toList();
    expect(
        editing
            .firstWhere(
                (f) => f.decoration.labelText == 'Total rated / operating amps')
            .controller
            .text,
        '10.0');
    expect(
        editing
            .firstWhere((f) =>
                f.decoration.labelText == 'Nameplate volts (single phase)')
            .controller
            .text,
        '120.0');
    await tester.tap(find.text('CANCEL'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('common appliance suggestion is dark, editable and practice-only',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    DwellingAppliance? saved;
    var practice = true;
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () async {
                      saved = await showDialog<DwellingAppliance>(
                          context: context,
                          builder: (_) => DwellingApplianceDialog(
                              practice: practice,
                              choice: dwellingApplianceChoices[2]));
                    },
                    child: const Text('OPEN'))))));
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    final fields =
        tester.widgetList<JobInputField>(find.byType(JobInputField)).toList();
    expect(fields[0].controller.text, 'Electric tank water heater');
    expect(fields[1].controller.text, '4500');
    expect(find.text('Assumed / practice rating'), findsNothing);
    expect(Theme.of(tester.element(find.byType(Dialog))).brightness,
        Brightness.dark);
    fields[1].controller.text = '5500';
    await saveAppliance(tester);
    await tester.pumpAndSettle();
    expect(saved!.unitVa, 5500);
    expect(saved!.assumed, isTrue);
    practice = false;
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    final actualFields =
        tester.widgetList<JobInputField>(find.byType(JobInputField)).toList();
    expect(actualFields[1].controller.text, isEmpty);
    await tester.tap(find.text('CANCEL'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'dryer entry hides motor fields without erasing existing saved metadata',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final existing = DwellingAppliance(
        name: 'Electric dryer',
        unitVa: 5000,
        nameplate: ApplianceNameplate(
            basis: ApplianceRatingBasis.va, value: 5000, volts: 240),
        neutralUse: EquipmentNeutral.mixed,
        motorAmps: 2,
        motorVolts: 120,
        assumed: true);
    DwellingAppliance? saved;
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () async {
                      saved = await showDialog<DwellingAppliance>(
                          context: context,
                          builder: (_) => DwellingApplianceDialog(
                              existing: existing, electricDryer: true));
                    },
                    child: const Text('OPEN'))))));
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    expect(find.text('Motor details (if this appliance has a motor)'),
        findsNothing);
    expect(find.text('Assumed / practice rating'), findsNothing);
    final fields = tester.widgetList<JobInputField>(find.byType(JobInputField));
    expect(
        fields.any((f) => (f.decoration.labelText ?? '').startsWith('Motor')),
        isFalse);
    await tester.tap(find.text('SAVE APPLIANCE'));
    await tester.pumpAndSettle();
    expect(saved!.motorAmps, 2);
    expect(saved!.motorVolts, 120);
    expect(saved!.assumed, isTrue);
    expect(saved!.neutralUse, EquipmentNeutral.mixed);
    expect(tester.takeException(), isNull);
  });
  test('fixed appliances discount only four or more qualifying appliances', () {
    final qualifying = DwellingAppliance(
        name: 'Appliance', unitVa: 1000, quantity: 3, qualifies: true);
    final other = DwellingAppliance(name: 'Small fixed appliance', unitVa: 200);
    final three = DwellingApplianceLoad2023([qualifying, other]);
    expect(three.qualifyingCount, 3);
    expect(three.demandVa, 3200);
    final four = DwellingApplianceLoad2023([
      qualifying,
      other,
      DwellingAppliance(name: 'Fourth', unitVa: 500, qualifies: true)
    ]);
    expect(four.qualifyingCount, 4);
    expect(four.connectedVa, 3700);
    expect(four.demandVa, 2825); // 3500 * .75 + 200
    expect(DwellingApplianceLoad2023([]).demandVa, 0);
    final unconfirmed = DwellingApplianceLoad2023(
        [DwellingAppliance(name: 'Unconfirmed', unitVa: 1000, quantity: 4)]);
    expect(unconfirmed.demandVa, 4000);
  });
  test('appliance validation and saved assumptions', () {
    final entry = DwellingAppliance(
        name: 'Example',
        unitVa: 1234.56789,
        quantity: 2,
        assumed: true,
        qualifies: true);
    final reopened = DwellingAppliance.fromJson(entry.toJson());
    expect(reopened.unitVa, 1234.56789);
    expect(reopened.assumed, isTrue);
    expect(reopened.qualifies, isTrue);
    for (final va in [0.0, -1.0, double.infinity, double.nan]) {
      expect(() => DwellingAppliance(name: 'Invalid', unitVa: va),
          throwsArgumentError);
    }
    expect(() => DwellingAppliance(name: '', unitVa: 100), throwsArgumentError);
    expect(() => DwellingAppliance(name: 'Invalid', unitVa: 100, quantity: 0),
        throwsArgumentError);
  });
  testWidgets('add appliance, worksheet Back, and saved appliance reopen',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'dwelling_general_2023_v1':
          '{"version":1,"area":"1500","small":"2","laundry":"1","practice":false}'
    });
    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('NEXT: FIXED APPLIANCES'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('NEXT: FIXED APPLIANCES'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('ADD APPLIANCE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ADD APPLIANCE'));
    await tester.pumpAndSettle();
    final fields =
        tester.widgetList<JobInputField>(find.byType(JobInputField)).toList();
    fields[0].controller.text = 'Dishwasher';
    fields[1].controller.text = '1500';
    fields
        .firstWhere(
            (f) => f.decoration.labelText == 'Quantity of identical appliances')
        .controller
        .text = '4';
    await tester.ensureVisible(find.text('Include in fixed-appliance group'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Include in fixed-appliance group'));
    await saveAppliance(tester);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('REVIEW WORKSHEET'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('REVIEW WORKSHEET'));
    await tester.pumpAndSettle();
    expect(find.text('9600 VA'), findsOneWidget); // 5100 + 6000 * .75
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('NEXT: FIXED APPLIANCES'), findsNothing);
    await tester.ensureVisible(find.text('1. GENERAL LOAD INPUTS'));
    await tester.tap(find.text('1. GENERAL LOAD INPUTS'));
    await tester.pumpAndSettle();
    expect(find.text('1500'), findsOneWidget);
    expect(find.text('NEXT: FIXED APPLIANCES'), findsOneWidget);
    await tester.ensureVisible(find.text('VIEW WORKSHEET'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('VIEW WORKSHEET'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('1. GENERAL LOAD INPUTS'));
    await tester.tap(find.text('1. GENERAL LOAD INPUTS'));
    await tester.pumpAndSettle();
    expect(find.text('1500'), findsOneWidget);
    expect(find.text('NEXT: FIXED APPLIANCES'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('SAVE PROGRESS'), 250,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('SAVE PROGRESS'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('dwelling_general_2023_v1'), contains('Dishwasher'));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('2. FIXED APPLIANCES'), 250,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('2. FIXED APPLIANCES'));
    await tester.pumpAndSettle();
    expect(find.text('Dishwasher'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test('Smith house general demand retains precision', () {
    final load = DwellingGeneralLoad2023(areaSquareFeet: 3575);
    expect(load.lightingVa, 10725);
    expect(load.connectedVa, 15225);
    expect(load.demandVa, 7278.75);
  });
  test('general demand tiers include the 120000 VA boundary', () {
    expect(DwellingGeneralLoad2023(areaSquareFeet: 1500).demandVa, 5100);
    expect(DwellingGeneralLoad2023(areaSquareFeet: 38500).demandVa, 43950);
    expect(DwellingGeneralLoad2023(areaSquareFeet: 39500).demandVa, 44700);
  });
  test('rejects invalid floor areas and insufficient required circuits', () {
    for (final area in [0.0, -1.0, double.nan, double.infinity, 1e308]) {
      expect(() => DwellingGeneralLoad2023(areaSquareFeet: area),
          throwsArgumentError);
    }
    expect(
        () => DwellingGeneralLoad2023(
            areaSquareFeet: 1000, smallApplianceCircuits: 1),
        throwsArgumentError);
    expect(
        () => DwellingGeneralLoad2023(areaSquareFeet: 1000, laundryCircuits: 0),
        throwsArgumentError);
  });
  testWidgets('practice worksheet saves, reopens, and rejects cleared inputs',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('LOAD PRACTICE EXAMPLE'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('VIEW WORKSHEET'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('VIEW WORKSHEET'));
    await tester.pumpAndSettle();
    expect(find.text('7278.75 VA'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('SAVE PROGRESS'), 250,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('SAVE PROGRESS'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('dwelling_general_2023_v1');
    expect(saved, contains('3575'));
    expect(saved, contains('"practice":true'));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await tester.pumpAndSettle();
    expect(find.text('3575'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear current inputs'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('SAVE PROGRESS'), 250,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('SAVE PROGRESS'));
    await tester.pumpAndSettle();
    expect(prefs.getString('dwelling_general_2023_v1'), saved);
    expect(tester.takeException(), isNull);
  });
}

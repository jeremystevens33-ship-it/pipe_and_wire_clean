import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/job_board_screen.dart';
import 'package:pipe_and_wire_clean/job_material_catalog.dart';
import 'package:pipe_and_wire_clean/job_material_entry.dart';
import 'package:pipe_and_wire_clean/job_material_voice.dart';
import 'package:pipe_and_wire_clean/job_input_field.dart';

Finder field(String label) => find.descendant(
    of: find.byWidgetPredicate(
        (w) => w is JobInputField && w.decoration.labelText == label),
    matching: find.byType(TextFormField));

void main() {
  testWidgets(
      'Custom actions create a reusable category independently of requests',
      (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: JobBoardScreen()));
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      final target = find.text(label).first;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('2. Job materials');
    await tap('ADD CUSTOM MATERIAL');
    await tester.enterText(field('Material name'), 'Cable marker');
    final category =
        find.widgetWithText(DropdownButtonFormField<String>, 'Category').first;
    await tester.ensureVisible(category);
    await tester.tap(category);
    await tester.pumpAndSettle();
    await tap('+ New Category');
    await tester.enterText(field('New category name'), 'Site Supplies');
    await tester.enterText(field('Size (optional)'), 'Large');
    await tap('Save Button');
    final prefs = await SharedPreferences.getInstance();
    Map data() => jsonDecode(prefs.getString('job_board_v1')!) as Map;
    expect(data()['generalMaterials'], isEmpty);
    expect(data()['materialButtons'][0]['category'], 'Site Supplies');
    expect(data()['materialButtons'][0]['quickSizes'], ['Large']);
    await tap('ADD CUSTOM MATERIAL');
    await tester.enterText(field('Material name'), 'Tape');
    await tester.ensureVisible(category);
    await tester.tap(category);
    await tester.pumpAndSettle();
    final savedCategory = find.text('Site Supplies').last;
    await tester.ensureVisible(savedCategory);
    await tester.tap(savedCategory);
    await tester.pumpAndSettle();
    await tester.enterText(field('Quantity'), '2');
    await tap('Add & Save');
    expect(data()['generalMaterials'].length, 1);
    expect(data()['materialButtons'].length, 2);
    await tap('ADD CUSTOM MATERIAL');
    await tester.enterText(field('Material name'), 'Rag');
    await tester.enterText(field('Quantity'), '3');
    await tap('Add Material');
    expect(data()['generalMaterials'].length, 2);
    expect(data()['materialButtons'].length, 2);
    await tap('Site Supplies');
    expect(find.text('Cable marker'), findsOneWidget);
    expect(find.text('Tape'), findsOneWidget);
    await tester.tap(find.byTooltip('Jobs and profile'));
    await tester.pumpAndSettle();
    await tap('New job');
    await tester.enterText(field('Job name'), 'Next job');
    await tap('Create job');
    expect(data()['generalMaterials'], isEmpty);
    expect(data()['materialButtons'].length, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Miscellaneous and low-voltage choices use appropriate units',
      (tester) async {
    MaterialChoice? selected;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: SingleChildScrollView(
              child: MaterialCategoryPicker(
        remembered: const [],
        onForget: (_) {},
        onCustom: (_) async => true,
        onPick: (choice) async {
          selected = choice;
          return true;
        },
      ))),
    ));
    for (final entry in {
      'Ceiling sensor': 'each',
      'Wall sensor': 'each',
      'Wall sensor switch': 'each',
      'Power pack': 'each',
      'CAT6 cable': 'feet',
      'CAT6 connector': 'each',
    }.entries) {
      final category = find.text('Misc. / Low Voltage');
      await tester.ensureVisible(category);
      await tester.tap(category);
      await tester.pumpAndSettle();
      expect(find.text('Other material'), findsOneWidget);
      if (!entry.key.startsWith('CAT6')) {
        await tester.tap(find.text('Lighting Controls'));
        await tester.pumpAndSettle();
      }
      final button = find.text(entry.key);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(
          selected?.buttonLabel,
          switch (entry.key) {
            'Ceiling sensor' => 'Ceiling occupancy sensor',
            'Wall sensor' => 'Wall occupancy sensor',
            'Wall sensor switch' => 'Wall occupancy sensor switch',
            _ => entry.key,
          });
      expect(selected?.units.first, entry.value);
    }
    expect(parseMaterialCommand('100 feet of CAT 6 cable', []).unit, 'feet');
    expect(parseMaterialCommand('12 ceiling occupancy sensors', []).name,
        'Ceiling occupancy sensor');
    expect(
        parseMaterialCommand('10 EMT eleven point two five degree elbows', [])
            .name,
        'EMT 11.25-degree bend');
    expect(parseMaterialCommand('25 channel nuts', []).name, 'Channel nut');
    expect(parseMaterialCommand('25 spring nuts', []).name, 'Spring nut');
  });

  testWidgets('Grouped boxes, reducing sizes and anchor selections work',
      (tester) async {
    MaterialChoice? selected;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: MaterialCategoryPicker(
                    remembered: const [],
                    onForget: (_) {},
                    onPick: (choice) async {
                      selected = choice;
                      return true;
                    })))));
    Future<void> tap(String label) async {
      final target = find.text(label);
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('Boxes');
    await tap('4/O');
    await tap('Deep');
    expect(selected!.name, '4/O deep box');
    await tap('Boxes');
    await tap('EA box');
    await tap('2 1/8"');
    expect(selected!.name, 'EA box');
    expect(selected!.defaultSize, '2 1/8"');
    await tap('Boxes');
    await tap('Extension box');
    await tap('5S extension');
    await tap('1 1/2"');
    expect(selected!.name, '5S extension box');
    expect(selected!.defaultSize, '1 1/2"');
    await tap('Washers & Bushings');
    expect(find.byTooltip('Next material buttons'), findsNothing);
    await tap('Washers');
    expect(find.text('Fender'), findsOneWidget);
    await tap('Lock ring');
    expect(find.text('Fender'), findsNothing);
    expect(find.text('Choose Lock ring size'), findsOneWidget);
    await tap('Reducing bushing');
    await tap('1"');
    await tap('1 1/2"');
    expect(selected!.defaultSize, '1" x 1 1/2"');
    await tap('Anchors');
    await tap('Drop-in anchor');
    await tap('3/8"');
    expect(selected!.name, 'Drop-in anchor');
    expect(selected!.defaultSize, '3/8"');
    await tap('Grounding & Bonding');
    await tap('Ground Pigtails');
    await tap('#12 AWG');
    expect(selected!.name, 'Ground pigtail');
    expect(tester.takeException(), isNull);
  });
  testWidgets('Expanded picker selects cable size and grounding materials',
      (tester) async {
    MaterialChoice? selected;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: MaterialCategoryPicker(
                    remembered: const [],
                    onForget: (_) {},
                    onPick: (choice) async {
                      selected = choice;
                      return true;
                    })))));
    Future<void> tap(String label) async {
      final target = find.text(label);
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('Wire & Cable');
    await tap('Cable');
    await tap('MC');
    await tap('12-2');
    expect(selected!.name, 'MC cable');
    expect(selected!.defaultSize, '12-2');
    expect(selected!.units.first, 'feet');
    await tap('Wire & Cable');
    await tap('Ground Pigtails');
    expect(find.text('#6 AWG'), findsNothing);
    await tap('#12 AWG');
    expect(selected!.name, 'Ground pigtail');
    expect(selected!.defaultSize, '#12 AWG');
    await tap('Grounding & Bonding');
    await tap('Ground lug');
    await tap('#12 AWG');
    expect(selected!.name, 'Ground lug');
    expect(selected!.defaultSize, '#12 AWG');
    expect(tester.takeException(), isNull);
  });
  test('Speech retains fitting subtype and separates size and count', () {
    final compression =
        parseMaterialCommand('25 half-inch EMT compression connectors', []);
    expect(compression.name, 'EMT compression connector');
    expect(compression.size, '1/2"');
    expect(compression.quantity, '25');
    expect(
        parseMaterialCommand(
            '12 three-quarter inch EMT set-screw couplings', []).name,
        'EMT set screw coupling');
    expect(parseMaterialCommand('4 half-inch liquidtight connectors', []).name,
        'Liquid-tight connector');
  });

  testWidgets('Fitting family expands subtypes and resets after adding',
      (tester) async {
    MaterialChoice? selected;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: MaterialCategoryPicker(
                    remembered: const [],
                    onForget: (_) {},
                    onPick: (choice) async {
                      selected = choice;
                      return true;
                    })))));
    await tester.tap(find.text('Connectors'));
    await tester.pumpAndSettle();
    expect(find.text('Compression'), findsNothing);
    await tester.tap(find.text('EMT'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compression'));
    await tester.pumpAndSettle();
    expect(selected!.name, 'EMT compression connector');
    expect(find.text('Choose connectors type'), findsNothing);
    await tester.tap(find.text('Couplings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rigid'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Three-piece'));
    await tester.tap(find.text('Three-piece'));
    await tester.pumpAndSettle();
    expect(selected!.name, 'Rigid three-piece coupling');
    for (final category in ['Connectors', 'Couplings']) {
      await tester.tap(find.text(category));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rigid'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Threadless'));
      await tester.tap(find.text('Threadless'));
      await tester.pumpAndSettle();
      expect(
          selected!.name,
          category == 'Connectors'
              ? 'Rigid threadless connector'
              : 'Rigid threadless coupling');
    }
    expect(tester.takeException(), isNull);
  });
  test('Legacy materials retain name, quantity, availability and custom unit',
      () {
    final material = JobMaterial.fromJson({
      'name': '3/4-inch EMT',
      'quantity': '2',
      'unit': 'bundles',
      'state': 'Purchased'
    });
    expect(material.name, '3/4-inch EMT');
    expect(material.size, '');
    final reloaded = JobMaterial.fromJson(material.toJson());
    expect(reloaded.unit, 'bundles');
    expect(reloaded.quantity, '2');
    expect(reloaded.state, 'Purchased');
  });

  test('Inch-size input formats common spoken and numeric sizes', () {
    for (final entry in {
      'half inch': '1/2"',
      'three-quarter inch': '3/4"',
      'one and a quarter inch': '1 1/4"',
      '.75': '3/4"',
      '1.5': '1 1/2"',
      '1-1/4"': '1 1/4"',
      '½″': '1/2"',
      'custom size': 'custom size'
    }.entries) {
      expect(formatMaterialInches(entry.key), entry.value);
    }
  });

  testWidgets(
      'Category entry and remembered custom buttons persist on a narrow phone',
      (tester) async {
    final task = BoardTask(
        id: 'materials-test',
        title: 'Garage lights',
        materials: [
          JobMaterial(name: 'Old fixture', quantity: '4', unit: 'each')
        ]);
    SharedPreferences.setMockInitialValues({
      'job_board_v1': jsonEncode({
        'tasks': [task.toJson()],
        'daily': []
      })
    });
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Future<void> tap(String text) async {
      final finder = find.text(text).first;
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> openMaterials() async {
      await tap('1. Task list');
      await tap('Garage lights');
      await tap('Materials');
    }

    Widget board() =>
        MaterialApp(theme: ThemeData.light(), home: const JobBoardScreen());
    await tester.pumpWidget(board());
    await tester.pumpAndSettle();
    await openMaterials();
    await tap('Connectors');
    await tap('EMT');
    await tap('Type not specified');
    expect(find.text('Quantity basis'), findsNothing);
    await tap('1/2"');
    final quantity = field('Quantity');
    await tester.enterText(quantity, '-1');
    await tap('Add');
    expect(find.text('Enter a quantity greater than zero'), findsOneWidget);
    await tester.enterText(quantity, '1.5');
    await tap('Add');
    expect(find.text('Enter a whole item count'), findsOneWidget);
    await tester.enterText(quantity, '12');
    await tap('Add');
    expect(tester.takeException(), isNull);
    final prefs = await SharedPreferences.getInstance();
    Map data() => jsonDecode(prefs.getString('job_board_v1')!) as Map;
    final materials = (data()['tasks'] as List).single['materials'] as List;
    expect(materials.first['name'], 'Old fixture');
    expect(materials.last['name'], 'EMT connector');
    expect(materials.last['size'], '1/2"');
    expect(materials.last['quantity'], '12');
    expect(materials.last['unit'], 'each');
    expect(find.text('Choose connectors type'), findsNothing);
    expect(find.widgetWithText(ChoiceChip, 'Needed'), findsNothing);
    await tap('Added materials (2)');
    await tap('EMT connector • 1/2"');
    expect(find.widgetWithText(ChoiceChip, 'Needed'), findsOneWidget);
    await tap('EMT connector • 1/2"');
    await tap('ADD CUSTOM MATERIAL');
    await tester.enterText(field('Material name'), 'Weatherproof cover');
    await tester.enterText(field('Quantity'), '3');
    expect(find.text('Save Button'), findsOneWidget);
    expect(find.text('Add Material'), findsOneWidget);
    await tap('Add & Save');
    expect((data()['materialButtons'] as List).single['name'],
        'Weatherproof cover');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(board());
    await tester.pumpAndSettle();
    await openMaterials();
    await tap('Misc. / Low Voltage');
    await tap('Weatherproof cover');
    expect(find.text('Material name'), findsNothing);
    await tester.enterText(field('Quantity'), '2');
    await tap('Add');
    expect((data()['materialButtons'] as List).length, 1);
    expect(((data()['tasks'] as List).single['materials'] as List).length, 4);
    await tap('Pipe');
    await tap('EMT');
    await tester.enterText(field('Size (optional)'), 'three-quarter inch');
    await tester.enterText(field('Quantity'), '6');
    await tap('Add');
    var lastMaterial =
        ((data()['tasks'] as List).single['materials'] as List).last;
    expect(lastMaterial['size'], '3/4"');
    expect(lastMaterial['unit'], 'feet');
    await tap('Wire & Cable');
    await tap('#12 AWG');
    await tester.enterText(field('Quantity'), '100');
    await tap('Add');
    lastMaterial = ((data()['tasks'] as List).single['materials'] as List).last;
    expect(lastMaterial['size'], '#12 AWG');
    expect(lastMaterial['unit'], 'feet');
    await tap('Misc. / Low Voltage');
    final remove = find.text('Weatherproof cover').first;
    await tester.ensureVisible(remove);
    await tester.pumpAndSettle();
    await tester.longPress(remove);
    await tester.pumpAndSettle();
    await tap('Remove');
    expect((data()['materialButtons'] as List), isEmpty);
    expect(((data()['tasks'] as List).single['materials'] as List).length, 6);
    expect(tester.takeException(), isNull);
    await tap('Garage lights');
    await tap('Garage lights');
    expect(find.text('Choose wire type'), findsNothing);
    expect(find.text('Pipe'), findsNothing);
    expect(find.text('Size (optional)'), findsNothing);
  });
}

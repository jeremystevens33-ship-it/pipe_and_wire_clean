import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;
import 'package:pipe_and_wire_clean/remembered_bender_setup.dart';
import 'package:pipe_and_wire_clean/kick_90.dart';
import 'package:pipe_and_wire_clean/back_to_back_90_2.dart';
import 'package:pipe_and_wire_clean/offset_starting_point_screen.dart';
import 'package:pipe_and_wire_clean/saddle_bend_screen.dart';
import 'package:pipe_and_wire_clean/bender_starting_point_screen.dart';
import 'package:pipe_and_wire_clean/segmented_90_plus_radius_screen.dart';
import 'package:pipe_and_wire_clean/rack_builder_11.dart';
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/bender_picker_dialog.dart';

void main() {
  test('iron hand heads resolve separately by size and conduit type', () {
    for (final (size, type) in [
      ('1.0', b.ConduitType.emt),
      ('0.75', b.ConduitType.rigid),
    ]) {
      final rows = b.getBenderPickerRows(conduitSize: size, conduitType: type);
      expect(rows.map((row) => row['label']), containsAll([
        'Ideal 74-033',
        'Ideal (Iron) 74-003',
        'Greenlee 842',
        'Greenlee (Iron) 842F',
      ]));
      final idealIron = b.matchingBenderModels(
          brand: 'Ideal (Iron)', conduitSize: size, conduitType: type).single;
      expect(idealIron.clr, 6 + 37 / 64);
      expect(idealIron.deduct, 8);
      final greenleeIron = b.matchingBenderModels(
          brand: 'Greenlee (Iron)', conduitSize: size, conduitType: type).single;
      expect(greenleeIron.clr, 6.5);
      expect(greenleeIron.deduct, 8);
    }
  });

  for (final (size, type, ideal, iron, aluminum) in [
    ('0.5', b.ConduitType.emt, '74-031', '56208', '56206'),
    ('0.75', b.ConduitType.emt, '74-032', '56209', '56207'),
    ('0.5', b.ConduitType.rigid, '74-032', '56209', '56207'),
  ]) {
    testWidgets('picker shows size/type-specific hand models for $size ${type.name}', (tester) async {
      String? chosen;
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(
        builder: (context) => TextButton(onPressed: () => showDialog<void>(
          context: context, builder: (_) => BenderPickerDialog(
            allBrands: b.getBenderPickerRows(conduitSize: size, conduitType: type),
            selectedBrand: 'Ideal', onSelected: (brand) => chosen = brand)),
          child: const Text('Choose bender'))))));
      await tester.tap(find.text('Choose bender'));
      await tester.pumpAndSettle();
      expect(find.text('Ideal'), findsOneWidget);
      expect(find.text(ideal), findsOneWidget);
      expect(find.text('Klein'), findsOneWidget);
      expect(find.text(iron), findsOneWidget);
      expect(find.text(aluminum), findsOneWidget);
      final selected = b.matchingBenderModels(brand: 'Ideal', conduitSize: size,
          conduitType: type).single;
      await tester.tap(find.byKey(const ValueKey('bender-vendor-Ideal')));
      await tester.pumpAndSettle();
      expect(chosen, isNull);
      await tester.tap(find.byKey(const ValueKey('bender-material-Ideal')));
      await tester.pump();
      expect(find.byType(BenderPickerDialog), findsOneWidget);
      expect(chosen, isNull);
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      expect(chosen, 'Ideal'); // Display labels must not change picker identity.
      expect(b.matchingBenderModels(brand: chosen!, conduitSize: size,
          conduitType: type).single, same(selected));

      await tester.tap(find.text('Choose bender'));
      await tester.pumpAndSettle();
      final vendor = find.byKey(const ValueKey('bender-vendor-Ideal'));
      final alum = find.byKey(const ValueKey('bender-material-Ideal'));
      final ironChoice = find.byKey(const ValueKey('bender-material-Ideal (Iron)'));
      expect(tester.getCenter(vendor).dy, tester.getCenter(ironChoice).dy);
      expect(tester.getCenter(alum).dx, lessThan(tester.getCenter(ironChoice).dx));
      await tester.tap(ironChoice);
      await tester.pumpAndSettle();
      expect(chosen, 'Ideal');
      await tester.tap(vendor);
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      expect(chosen, 'Ideal (Iron)');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final (brand, expected) in [
    ('Ideal', 'Ideal 74-032'),
    ('Greenlee', 'Greenlee 841'),
    ('Gardner Bender', 'Gardner Bender 961 Big Ben'),
    ('Milwaukee', 'Milwaukee 48-22-4081'),
    ('Klein (Iron)', 'Klein (Iron) 56209'),
    ('Klein (Aluminum)', 'Klein (Aluminum) 56207'),
    (b.greenlee555ClassicBrand, b.greenlee555ClassicBrand),
    (b.greenlee555CxDxSingleBrand, b.greenlee555CxDxSingleBrand),
  ]) {
    testWidgets('selected $brand row shows catalog model without repeating machine identity', (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final selected = b.matchingBenderModels(brand: brand, conduitSize: '0.75',
          conduitType: b.ConduitType.emt).single;
      var changes = 0;
      await tester.pumpWidget(MaterialApp(home: Scaffold(body:
          CurrentBenderSetup(bender: selected, onChange: () => changes++))));
      expect(find.text('$expected · 3/4" EMT'), findsOneWidget);
      await tester.tap(find.text('Change Bender'));
      expect(changes, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  final model = b.matchingBenderModels(brand: b.greenlee555ClassicBrand,
    conduitSize: '2.0', conduitType: b.ConduitType.rigid).single;

  setUp(() async {
    await RememberedBenderSetup.load();
    SharedPreferences.setMockInitialValues({});
  });

  test('identity survives a fresh preferences instance without copying catalog numbers', () async {
    await RememberedBenderSetup.remember(model);
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(RememberedBenderSetup.storageKey)!;
    expect(raw, isNot(contains('deduct')));
    expect(raw, isNot(contains('clr')));
    SharedPreferences.setMockInitialValues({RememberedBenderSetup.storageKey: raw});
    final restored = await RememberedBenderSetup.load();
    expect(restored, same(model));
    expect(restored!.conduitType, b.ConduitType.rigid);
  });

  test('latest change wins and unsupported sizes, materials and deleted customs do not restore', () async {
    final hydraulic = b.matchingBenderModels(brand: b.greenlee881CtOneShotBrand,
      conduitSize: '4.0', conduitType: b.ConduitType.emt).single;
    await Future.wait([RememberedBenderSetup.remember(model), RememberedBenderSetup.remember(hydraulic)]);
    expect((await RememberedBenderSetup.load())!.brand, b.greenlee881CtOneShotBrand);
    expect(RememberedBenderSetup.resolve(brand: hydraulic.brand, size: '1.0', type: b.ConduitType.emt), isNull);
    expect(RememberedBenderSetup.resolve(brand: model.brand, size: '2.0', type: b.ConduitType.pvc), isNull);
    final custom = b.Bender(brand: 'My shoe', model: 'Shop A', conduitSize: '1.0',
      conduitType: b.ConduitType.emt, deduct: 8, gain: 4, clr: 5);
    await RememberedBenderSetup.remember(custom);
    expect(await RememberedBenderSetup.load(), isNull);
    expect(await RememberedBenderSetup.load(custom: [custom]), same(custom));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(RememberedBenderSetup.storageKey, '{broken');
    expect(await RememberedBenderSetup.load(), isNull);
  });

  for (final screen in <Widget>[
    const Kick90Screen(), const BackToBack90ScreenV2(), const OffsetStartingPointScreen(),
    const SaddleBendScreen(), const BenderStartingPointScreen(), const Segmented90PlusRadiusScreen(),
  ]) {
    testWidgets('${screen.runtimeType} can reuse a remembered setup and offers Change Bender', (tester) async {
      await tester.runAsync(() => RememberedBenderSetup.remember(model));
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final stored = await tester.runAsync(() => RememberedBenderSetup.load());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Select Pipe Size'), findsOneWidget);
      if (screen is! Segmented90PlusRadiusScreen) {
        expect(find.text('Select Bender Brand'), findsOneWidget);
      }
      expect(find.text('Change Bender'), findsNothing);
      await tester.ensureVisible(find.text('Use Previous'));
      await tester.tap(find.text('Use Previous'));
      await tester.pump();
      final dynamic state = tester.state(find.byType(screen.runtimeType));
      expect(find.byType(CurrentBenderSetup), findsOneWidget,
        reason: 'stored=${stored?.brand}, last=${state.lastBenderBrand}');
      final summary = tester.widget<CurrentBenderSetup>(find.byType(CurrentBenderSetup));
      expect(summary.bender.brand, model.brand);
      expect(summary.bender.conduitSize, '2.0');
      expect(summary.bender.conduitType, b.ConduitType.rigid);
      expect(summary.bender.deduct, model.deduct);
      expect(find.text('Change Bender'), findsOneWidget);
      await tester.ensureVisible(find.text('Change Bender'));
      await tester.tap(find.text('Change Bender'));
      await tester.pump(); await tester.pump(const Duration(milliseconds: 400));
      final customAction = find.descendant(
        of: find.byType(BenderPickerDialog),
        matching: find.text('Create / Edit Custom Bender'),
      );
      expect(customAction, findsOneWidget);
      // Dismissing the picker must keep the recalled setup intact.
      Navigator.of(tester.element(find.byType(BenderPickerDialog))).pop();
      await tester.pump(); await tester.pump(const Duration(milliseconds: 400));
      expect(tester.widget<CurrentBenderSetup>(find.byType(CurrentBenderSetup))
        .bender, same(summary.bender));
      await tester.tap(find.text('Change Bender'));
      await tester.pump(); await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(customAction);
      await tester.pump(); await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(BenderPickerDialog), findsNothing);
      expect(find.text('Save Custom Bender'), findsWidgets);
      final retained = await tester.runAsync(() => RememberedBenderSetup.load());
      expect(retained!.brand, model.brand);
      expect(retained.conduitSize, model.conduitSize);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('changing size/material retains only a supported bender and persists the new selection', (tester) async {
    await tester.runAsync(() => RememberedBenderSetup.remember(model));
    await tester.pumpWidget(const MaterialApp(home: Kick90Screen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.runAsync(() => RememberedBenderSetup.load());
    await tester.pump();
    await tester.tap(find.text('Use Previous'));
    await tester.pump();
    final emt = find.text('EMT').first;
    await tester.ensureVisible(emt);
    await tester.tap(emt);
    await tester.pump();
    var summary = tester.widget<CurrentBenderSetup>(find.byType(CurrentBenderSetup));
    expect(summary.bender.brand, model.brand);
    expect(summary.bender.conduitType, b.ConduitType.emt);
    final change = find.text('Change Bender');
    await tester.ensureVisible(change);
    await tester.tap(change);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final choice = find.text(b.greenlee555CxDxComboBrand);
    await tester.ensureVisible(choice);
    await tester.tap(choice);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    summary = tester.widget<CurrentBenderSetup>(find.byType(CurrentBenderSetup));
    expect(summary.bender.brand, b.greenlee555CxDxComboBrand);
    final dynamic kick = tester.state(find.byType(Kick90Screen));
    kick.stubCtrl.text = '12';
    kick.kickCtrl.text = '3';
    kick.angleCtrl.text = '30';
    kick.legCtrl.text = '65';
    Future<void> tapMethodStep(String label) async {
      final control = find.text(label);
      await tester.ensureVisible(control);
      await tester.tap(control);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }
    Color methodColor(String label) {
      final container = find.ancestor(
        of: find.text(label), matching: find.byType(Container)).first;
      final decor = tester.widget<Container>(container).decoration as BoxDecoration;
      return (decor.gradient as LinearGradient).colors.first;
    }
    await tapMethodStep('Done');
    await tapMethodStep('Continue');
    expect(methodColor('USE HOOK'), const Color(0xFF8A1010));
    await tapMethodStep('USE CENTERLINE');
    expect(methodColor('USE CENTERLINE'), const Color(0xFF8A1010));
    expect(methodColor('USE HOOK'), isNot(const Color(0xFF8A1010)));

    await tester.pumpWidget(const MaterialApp(home: SaddleBendScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.runAsync(() => RememberedBenderSetup.load());
    await tester.pump();
    await tester.tap(find.text('Use Previous'));
    await tester.pump();
    expect(tester.widget<CurrentBenderSetup>(find.byType(CurrentBenderSetup)).bender.brand,
      b.greenlee555CxDxComboBrand);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  for (final count in ['', '3']) {
    testWidgets('new Rack Builder offers previous setup with pipe count "$count"', (tester) async {
      await tester.runAsync(() => RememberedBenderSetup.remember(model));
      final rack = RackState();
      addTearDown(rack.dispose);
      await tester.pumpWidget(MaterialApp(home: ChangeNotifierProvider.value(
        value: rack, child: const RackBuilderScreen())));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.runAsync(() => RememberedBenderSetup.load());
      await tester.pump();
      final dynamic state = tester.state(find.byType(RackBuilderScreen));
      expect(state.rackDefaultPipeSizeCtl.text, isEmpty);
      expect(state.lastBenderBrand, isNull);
      state.rackPipeCountCtl.text = count;
      await tester.pump();
      await tester.ensureVisible(find.text('Use Previous'));
      await tester.tap(find.text('Use Previous'));
      await tester.pump();
      expect(state.rackDefaultPipeSizeCtl.text, '2"');
      expect(state.rackPipeCountCtl.text, count);
      expect(state.lastBenderBrand, model.brand);
      expect(rack.allConduits.first.conduitType.name, 'grc');
      final reset = find.byKey(const ValueKey('rack-reset-1. RACK SETUP'));
      await tester.ensureVisible(reset);
      await tester.tap(reset);
      await tester.pump();
      expect(state.rackDefaultPipeSizeCtl.text, isEmpty);
      expect(state.lastBenderBrand, isNull);
      expect(find.text('Use Previous'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('Rack Change Bender can leave custom setup for a catalog bender', (tester) async {
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rack = RackState();
    addTearDown(rack.dispose);
    await tester.pumpWidget(MaterialApp(home: ChangeNotifierProvider.value(
      value: rack,
      child: const RackBuilderScreen(startFromBoxTransition: true,
        boxLayoutPipeSizes: ['1/2"', '1/2"', '1/2"'], boxLayoutSpacing: 2,
        boxLayoutConduitType: 'EMT'),
    )));
    await tester.pump();
    Future<void> tap(String text) async {
      await tester.ensureVisible(find.text(text).last);
      await tester.tap(find.text(text).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tap('Select Bender Brand (1/2")');
    await tap('Ideal');
    await tap('74-031');
    await tap('Change Bender');
    await tap('Create / Edit Custom Bender');
    expect(find.byType(BenderPickerDialog), findsNothing);
    expect(find.text('Save Custom Bender'), findsWidgets);
    expect((await tester.runAsync(() => RememberedBenderSetup.load()))!.brand, 'Ideal');
    await tap('Custom');
    await tap('Milwaukee 48-22-4080');
    expect(find.text('Save Custom Bender'), findsNothing);
    expect(find.textContaining('48-22-4080'), findsOneWidget);
    await tap('Change Bender');
    await tap('Ideal');
    await tap('74-031');
    expect(find.textContaining('74-031'), findsOneWidget);
    final reset = find.byKey(const ValueKey('rack-reset-2. BENDER & CONDUIT SIZE'));
    await tester.ensureVisible(reset);
    await tester.tap(reset);
    await tester.pump();
    expect(find.text('Select Bender Brand (1/2")'), findsOneWidget);
    await tap('Use Previous');
    expect(find.textContaining('74-031'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('unsupported size clears the remembered hydraulic bender data', (tester) async {
    final hydraulic = b.matchingBenderModels(brand: b.greenlee881CtOneShotBrand,
      conduitSize: '4.0', conduitType: b.ConduitType.emt).single;
    await tester.runAsync(() => RememberedBenderSetup.remember(hydraulic));
    await tester.pumpWidget(const MaterialApp(home: Kick90Screen()));
    await tester.runAsync(() => RememberedBenderSetup.load());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Use Previous'));
    await tester.pump();
    await tester.tap(find.text('4"').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('1"').last);
    await tester.pump();
    final dynamic state = tester.state(find.byType(Kick90Screen));
    expect(state.currentBenderSetup, isNull);
    expect(state.takeUpCtrl.text, isEmpty);
    expect(state.radiusCtrl.text, isEmpty);
    expect(find.text('Select Bender Brand'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Kick 90 hides Use Previous if no setup was saved', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Kick90Screen()));
    await tester.runAsync(() => RememberedBenderSetup.load());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Use Previous'), findsNothing);
    expect(find.text('Select Pipe Size'), findsOneWidget);
    expect(find.text('Select Bender Brand'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  for (final screen in <Widget>[
    const Kick90Screen(), const BackToBack90ScreenV2(), const OffsetStartingPointScreen(),
    const SaddleBendScreen(), const BenderStartingPointScreen(), const Segmented90PlusRadiusScreen(),
  ]) {
    testWidgets('${screen.runtimeType} keeps the brand empty when choosing a compatible size manually', (tester) async {
      await tester.runAsync(() => RememberedBenderSetup.remember(model));
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.runAsync(() => RememberedBenderSetup.load());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Use Previous'), findsOneWidget);
      expect(find.byIcon(Icons.refresh).hitTestable(), findsOneWidget);
      await tester.tap(find.text('Select Pipe Size'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('2"').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Use Previous'), findsNothing);
      expect(find.text('Select Bender Brand'), findsOneWidget);
      expect(find.text('Change Bender'), findsNothing);
      expect((await tester.runAsync(() => RememberedBenderSetup.load()))?.brand, model.brand);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('one reset tap clears ${screen.runtimeType} and leaves the saved setup available', (tester) async {
      await tester.runAsync(() => RememberedBenderSetup.remember(model));
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.runAsync(() => RememberedBenderSetup.load());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.ensureVisible(find.text('Use Previous'));
      await tester.tap(find.text('Use Previous'));
      await tester.pump();
      expect(find.byType(CurrentBenderSetup), findsOneWidget);
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Select Pipe Size'), findsOneWidget);
      expect(find.byType(CurrentBenderSetup), findsNothing);
      expect(find.text('Use Previous'), findsOneWidget);
      await tester.tap(find.text('Use Previous'));
      await tester.pump();
      expect(find.byType(CurrentBenderSetup), findsOneWidget);
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.text('Select Pipe Size'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text(b.pipeSizes[model.conduitSize]!).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Select Bender Brand'), findsOneWidget);
      expect(find.byType(CurrentBenderSetup), findsNothing);
      expect((await tester.runAsync(() => RememberedBenderSetup.load()))?.brand, model.brand);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

  }

  testWidgets('Start New Bend clears measurements and keeps the same setup', (tester) async {
    await tester.runAsync(() => RememberedBenderSetup.remember(model));
    await tester.pumpWidget(const MaterialApp(home: Kick90Screen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.runAsync(() => RememberedBenderSetup.load());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Use Previous'));
    await tester.pump();
    final dynamic state = tester.state(find.byType(Kick90Screen));
    expect(state.currentBenderSetup, isNotNull);
    state.stubCtrl.text = '60';
    state.kickCtrl.text = '12';
    state.angleCtrl.text = '30';
    state.legCtrl.text = '60';
    await tester.pump();
    state.calculate();
    await tester.pump();
    expect(state.markAOut, isNotEmpty);
    final restart = find.text('Start New Bend');
    await tester.scrollUntilVisible(restart, 300, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(restart);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(restart);
    await tester.pump();
    await tester.runAsync(() => RememberedBenderSetup.load());
    await tester.pump();
    expect(state.stubCtrl.text, isEmpty);
    expect(state.kickCtrl.text, isEmpty);
    expect(state.currentBenderSetup.brand, model.brand);
    expect(state.currentBenderSetup.conduitType, b.ConduitType.rigid);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Hub edit retains frozen benders and does not rewrite the new-work preference', (tester) async {
    await tester.runAsync(() => RememberedBenderSetup.remember(model));
    final rack = RackState();
    addTearDown(rack.dispose);
    rack.setPipeProgressionOffsets([0], sizes: ['1"']);
    rack.assignBenderToSize(b.matchingBenderModels(brand: b.greenlee555CxDxSingleBrand,
      conduitSize: '1.0', conduitType: b.ConduitType.emt).single);
    rack.setStubLength(60);
    rack.setLegLength(40);
    final saved = rack.captureResult({'view': 'parallel90', 'style': 'Parallel',
      'kickDirection': 'right', 'kickVertical': 'up', 'spacingMode': 'Center to center',
      'enteredSpacing': '2"'});
    final before = jsonEncode(saved.toJson());
    await tester.pumpWidget(MaterialApp(home: ChangeNotifierProvider(
      create: (_) => RackState.fromSavedResult(saved),
      child: RackBuilderScreen(editingResult: saved, editingStepNumber: 1))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(jsonEncode(saved.toJson()), before);
    expect((await tester.runAsync(() => RememberedBenderSetup.load()))!.brand, model.brand);
    final dynamic state = tester.state(find.byType(RackBuilderScreen));
    expect(state.rack.allConduits.first.benderBrand, b.greenlee555CxDxSingleBrand);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}

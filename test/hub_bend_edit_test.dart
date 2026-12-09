import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/rack_builder_11.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;

Map<String, String> settings(String view) => {
  'view': view, 'style': 'Same Angle', 'kickDirection': 'right',
  'kickVertical': 'up', 'spacingMode': 'Center to center',
  'enteredSpacing': '4"', 'strutLength': '12"', 'asset': '',
};

RackState makeRack() {
  final rack = RackState();
  rack.setPipeProgressionOffsets([0, 4], sizes: ['1"', '1"']);
  rack.assignBenderToSize(b.matchingBenderModels(brand: b.greenlee555ClassicBrand,
    conduitSize: '1.0', conduitType: b.ConduitType.emt).single);
  rack.setCalcMode(RackCalcMode.parallel90);
  rack.setStubLength(60);
  rack.setLegLength(40);
  rack.addBendSegment('My bend', 90, rack.current.ol, stub: 60, leg: 40,
    savedResult: rack.captureResult(settings('parallel90')), multiplier: 2,
    direction: 'left');
  return rack;
}

String snapshot(RackState rack) {
  final ids = <Object, int>{};
  return jsonEncode(rack.toProjectJson((id) => ids.putIfAbsent(id, () => ids.length)));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('draft is isolated; Apply replaces one stable stage and marks later results for review', () {
    final rack = makeRack();
    addTearDown(rack.dispose);
    final first = rack.runSequence.first;
    rack.addStraightSegment(120);
    rack.addBendSegment('Later bend', 90, rack.current.ol, stub: 60, leg: 40,
      savedResult: rack.captureResult(settings('parallel90')), multiplier: 2);
    final downstream = rack.runSequence.last;
    final old = snapshot(rack);
    final draft = rack.draftForBendEdit(first.id)!;
    addTearDown(draft.dispose);
    draft.setStubLength(72);
    expect(snapshot(rack), old);
    final saved = draft.captureResult(settings('parallel90'));
    draft.addBendSegment('90', 90, draft.current.ol, stub: 72, leg: 40,
      savedResult: saved, multiplier: 2, direction: 'left');
    expect(rack.applyBendEdit(first.id, draft.runSequence.last), isTrue);
    expect(rack.runSequence, hasLength(3));
    expect(rack.runSequence.first.id, same(first.id));
    expect(rack.runSequence.first.label, 'My bend');
    expect(rack.runSequence.first.savedResult!.inputs['Stub'], 72);
    expect(rack.runSequence.last.id, same(downstream.id));
    expect(rack.runSequence.last.savedResult!.pipes.first.markA,
      downstream.savedResult!.pipes.first.markA);
    expect(rack.runSequence.last.savedResult!.settings['needsReview'], contains('Step 1 changed'));
    expect(rack.totalRunLength, closeTo(first.length + 12 + 120 + downstream.length, 1e-8));
    expect(rack.projectMaterialSummary.footage, greaterThan(0));
    expect(rack.projectMaterialSummary.footage, greaterThan(
      (first.savedResult!.pipes.map((p) => p.markC).reduce((a, c) => a + c)) / 12));
  });

  test('shared branch history and missing snapshots cannot be edited', () {
    final rack = makeRack();
    addTearDown(rack.dispose);
    final stage = rack.runSequence.first;
    final child = rack.forkBranch([0]);
    addTearDown(child.dispose);
    final before = snapshot(rack);
    expect(rack.draftForBendEdit(stage.id), isNull);
    expect(rack.applyBendEdit(stage.id, stage), isFalse);
    expect(snapshot(rack), before);
    rack.addBendSegment('Old step', 90, 100);
    expect(rack.draftForBendEdit(rack.runSequence.last.id), isNull);
  });

  testWidgets('Hub menu reopens Edit Step without changing the original on Cancel', (tester) async {
    tester.view.physicalSize = const Size(600, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rack = makeRack();
    addTearDown(rack.dispose);
    await tester.pumpWidget(MaterialApp(home: ChangeNotifierProvider.value(
      value: rack, child: const RackBuilderScreen())));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('H'));
    await tester.pump();
    final before = snapshot(rack);
    final menu = find.byKey(const ValueKey('hub-step-menu-1'));
    await tester.ensureVisible(menu);
    await tester.tap(menu);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Edit Step'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Editing Step 1'), findsOneWidget);
    await tester.tap(find.text('Cancel').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(snapshot(rack), before);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });

  test('later supports shift by edited stage support length, with labels preserved', () {
    final rack = makeRack();
    addTearDown(rack.dispose);
    final stage = rack.runSequence.first;
    rack.addStraightSegment(120);
    rack.addPlannedSupport(150, label: 'My support');
    final draft = rack.draftForBendEdit(stage.id)!;
    addTearDown(draft.dispose);
    draft.setStubLength(72);
    draft.addBendSegment('Replacement', 90, draft.current.ol, stub: 72, leg: 40,
      savedResult: draft.captureResult(settings('parallel90')), multiplier: 2);
    rack.applyBendEdit(stage.id, draft.runSequence.last);
    expect(rack.supportPositions, contains(162));
    expect(rack.getSupportLabel(162), 'My support');
  });

  test('editing the box starting rise updates the rack height and retains riser pieces', () {
    final rack = RackState();
    addTearDown(rack.dispose);
    rack.setPipeProgressionOffsets([0], sizes: ['1"']);
    rack.setIsFromBox(true);
    rack.setFloorReference(72, fromBox: true);
    rack.setFloorReference(180, fromBox: false, strutToTop: true);
    rack.setStubLength(72);
    rack.setLegLength(40);
    rack.addBendSegment('Starting 90', 90, 148, stub: 72, leg: 40,
      riserCuts: [36], savedResult: rack.captureResult(settings('parallel90')));
    final stage = rack.runSequence.first;
    final draft = rack.draftForBendEdit(stage.id)!;
    addTearDown(draft.dispose);
    draft.setStubLength(84);
    final result = RunSegment(type: RunSegmentType.bend, label: 'Starting 90',
      length: 160, stub: 84, leg: 40, degrees: 90, riserCuts: [36],
      savedResult: draft.captureResult(settings('parallel90')));
    rack.applyBendEdit(stage.id, result);
    expect(rack.startingRackAboveFloor, 192);
    expect(rack.startingBoxAboveFloor, 72);
    expect(rack.runSequence.first.riserCuts, [36]);
    expect(rack.runSequence.first.isBoxTransition, isTrue);
  });

  test('kick and rolling-offset drafts restore the original calculation inputs', () {
    for (final mode in [RackCalcMode.kick90, RackCalcMode.rollingOffset]) {
      final rack = makeRack();
      addTearDown(rack.dispose);
      rack.setCalcMode(mode);
      if (mode == RackCalcMode.kick90) {
        rack.setKick90Inputs(stub: 28, height: 12, angle: 30, leg: 60,
          matchBendDistance: 24, gain: 4, takeup: 9, clr: 7, pipeOD: 1.163,
          method: b.BendingMethod.hook, style: Kick90RackStyle.sameAngle,
          size: '1"');
      } else {
        rack.setRollingOffsetInputs(distanceToObstruction: 35, verticalOffset: 12,
          horizontalOffset: 8, overallLengthValue: 100, bendAngleValue: 30);
      }
      rack.addBendSegment('Edit this', 90, 100,
        savedResult: rack.captureResult(settings(mode == RackCalcMode.kick90 ? 'kick90' : 'offset')));
      final before = snapshot(rack);
      final draft = rack.draftForBendEdit(rack.runSequence.last.id)!;
      addTearDown(draft.dispose);
      expect(draft.calcMode, mode);
      expect(draft.runSequence, hasLength(1));
      expect(draft.kickStubLength, rack.kickStubLength);
      expect(draft.kickLegLength, rack.kickLegLength);
      expect(draft.offsetHorizontal, rack.offsetHorizontal);
      expect(draft.overallLength, rack.overallLength);
      expect(draft.allConduits.first.benderTakeup, rack.allConduits.first.benderTakeup);
      draft.setLegLength(10);
      expect(snapshot(rack), before);
    }
  });

  for (final cancel in [false, true]) {
    testWidgets('90 editor ${cancel ? 'Cancel preserves the rack' : 'Save replaces the existing step'}', (tester) async {
      tester.view.physicalSize = const Size(430, 950);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final rack = makeRack();
      addTearDown(rack.dispose);
      final stage = rack.runSequence.first;
      final before = snapshot(rack);
      await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) => Scaffold(
        body: TextButton(onPressed: () async {
          final replacement = await Navigator.push<RunSegment>(context, MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider(create: (_) => rack.draftForBendEdit(stage.id)!,
              child: RackBuilderScreen(editingResult: stage.savedResult, editingStepNumber: 1))));
          if (replacement != null) rack.applyBendEdit(stage.id, replacement);
        }, child: const Text('Edit'))))));
      await tester.tap(find.text('Edit'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final dynamic state = tester.state(find.byType(RackBuilderScreen));
      expect(state.stubCtl.text, '60"');
      expect(tester.widget<ElevatedButton>(find.byKey(const ValueKey('save-hub-step'))).onPressed, isNull);
      state.stubCtl.text = '72';
      if (cancel) {
        await tester.tap(find.text('Cancel').last);
      } else {
        final calculate = find.byKey(const ValueKey('rack-90-measurement-action'));
        await tester.ensureVisible(calculate);
        await tester.tap(calculate);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(find.byKey(const ValueKey('save-hub-step')));
      }
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Edit'), findsOneWidget);
      if (cancel) {
        expect(snapshot(rack), before);
      } else {
        expect(rack.runSequence, hasLength(1));
        expect(rack.runSequence.first.id, same(stage.id));
        expect(rack.runSequence.first.savedResult!.inputs['Stub'], 72);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
    });
  }

  for (final mode in [RackCalcMode.kick90, RackCalcMode.offset, RackCalcMode.rollingOffset]) {
    testWidgets('${mode.name} reopens, recalculates and saves into the same Hub stage', (tester) async {
      tester.view.physicalSize = const Size(500, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final rack = makeRack();
      addTearDown(rack.dispose);
      rack.setCalcMode(mode);
      if (mode == RackCalcMode.kick90) {
        final model = b.matchingBenderModels(brand: b.greenlee555ClassicBrand,
          conduitSize: '1.0', conduitType: b.ConduitType.emt).single;
        rack.setKick90Inputs(stub: 28, height: 12, angle: 30, leg: 60,
          matchBendDistance: 24, gain: model.gain, takeup: model.deduct,
          clr: model.clr, pipeOD: b.emtOD['1.0']!, method: b.BendingMethod.hook,
          style: Kick90RackStyle.sameAngle, size: '1"');
      } else if (mode == RackCalcMode.offset) {
        rack.setOffsetInputs(distanceToObstruction: 30, offsetHeightValue: 12,
          overallLengthValue: 110, bendAngleValue: 30);
      } else {
        rack.setOffsetDirection(-1);
        rack.setRollingOffsetInputs(distanceToObstruction: 30, verticalOffset: 12,
          horizontalOffset: 8, overallLengthValue: 110, bendAngleValue: 30);
      }
      final saved = rack.captureResult(settings(mode == RackCalcMode.kick90 ? 'kick90' : 'offset'));
      rack.addBendSegment('Target', 90, 100, savedResult: saved,
        stub: mode == RackCalcMode.kick90 ? 28 : null,
        leg: mode == RackCalcMode.kick90 ? 60 : null, multiplier: 2);
      final stage = rack.runSequence.last;
      await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) => Scaffold(
        body: TextButton(onPressed: () async {
          final replacement = await Navigator.push<RunSegment>(context, MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider(create: (_) => rack.draftForBendEdit(stage.id)!,
              child: RackBuilderScreen(editingResult: saved, editingStepNumber: 2))));
          if (replacement != null) rack.applyBendEdit(stage.id, replacement);
        }, child: const Text('Open editor'))))));
      await tester.tap(find.text('Open editor'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final dynamic state = tester.state(find.byType(RackBuilderScreen));
      if (mode == RackCalcMode.kick90) {
        expect(state.kickStubCtl.inches, 28);
        state.kickStubCtl.setInches(30.0);
      } else if (mode == RackCalcMode.offset) {
        expect(state.offsetHeightCtl.text, '12"');
        state.offsetHeightCtl.text = '14';
      } else {
        expect(state.rollingHorizontalCtl.text, '8"');
        state.rollingHorizontalCtl.text = '10';
      }
      for (var i = 0; i < 2; i++) {
        final proceed = find.text(mode == RackCalcMode.kick90 ? 'Continue' : 'CONTINUE');
        final all = proceed.last;
        await tester.ensureVisible(all);
        await tester.tap(all);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        if (find.text('CALCULATE').evaluate().isNotEmpty) break;
      }
      final calculate = find.text('CALCULATE').last;
      await tester.ensureVisible(calculate);
      await tester.tap(calculate);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.byKey(const ValueKey('save-hub-step')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Open editor'), findsOneWidget);
      expect(rack.runSequence, hasLength(2));
      expect(rack.runSequence.last.id, same(stage.id));
      final inputs = rack.runSequence.last.savedResult!.inputs;
      expect(inputs[mode == RackCalcMode.kick90 ? 'Kick stub' :
        mode == RackCalcMode.offset ? 'Offset height' : 'Horizontal roll'],
        mode == RackCalcMode.kick90 ? 30 : mode == RackCalcMode.offset ? 14 : 10);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
    });
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;
import 'package:pipe_and_wire_clean/kick_rack_handoff.dart';
import 'package:pipe_and_wire_clean/rack_builder_11.dart';
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/saved_bend_result.dart';

void main() {
  test('Vertical destination checks direction, bent length and stock boundaries', () {
    expect(RackState.verticalPanelStraightCuts(backOf90: 144, entryHeight: 12,
        bentLength: 12, up: false), [120]);
    expect(RackState.verticalPanelStraightCuts(backOf90: 144, entryHeight: 408.25,
        bentLength: 24, up: true), [120, 120, .25]);
    expect(RackState.verticalPanelStraightCuts(backOf90: 144, entryHeight: 168,
        bentLength: 24, up: true), isEmpty);
    expect(RackState.verticalPanelStraightCuts(backOf90: 144, entryHeight: 156,
        bentLength: 24, up: true), isNull);
    expect(RackState.verticalPanelStraightCuts(backOf90: 144, entryHeight: 180,
        bentLength: 24, up: false), isNull);
  });

  for (final up in [false, true]) {
    test('Regular 90 ${up ? 'up' : 'down'} splits a destination into stock pieces', () {
      final rack = RackState()
        ..setPipeProgressionOffsets([0, 3], sizes: ['1"', '1"'])
        ..setFloorReference(144, fromBox: false, strutToTop: true)
        ..setCalcMode(RackCalcMode.parallel90)
        ..setParallel90Direction(up ? 'up' : 'down')
        ..setParallel90BenderData(gain: 4, takeup: 8, clr: 6.5, pipeOD: 1.163)
        ..setStubLength(60);
      addTearDown(rack.dispose);
      final back = up ? rack.floorElevation!.backOfUp90! : rack.floorElevation!.backOfDown90!;
      final entry = up ? 360.0 : 0.0;
      final travel = (entry - back) * (up ? 1 : -1);
      rack.setLegLength(travel);
      final plan = rack.planPanelDrop90(40)!;
      final saved = rack.captureResult({'view': 'parallel90', 'panelEntryAboveFloor': '$entry'},
          panelBentDrop: plan.bentDrop, panelStraightCuts: plan.straightCuts);
      expect(saved.pipes.every((pipe) => pipe.markC <= 120), isTrue);
      expect(plan.straightCuts.fold(0.0, (sum, cut) => sum + cut), closeTo(travel - 40, 1e-8));
      rack.addBendSegment('90° Rack', 90, 60 + travel - 4, stub: 60,
          leg: travel, direction: up ? 'up' : 'down', multiplier: 2, savedResult: saved);
      expect(rack.floorElevation!.top, closeTo(entry, 1e-8));
      expect(rack.floorElevation!.bottom, closeTo(entry, 1e-8));
      expect(rack.supportRunLength - rack.supportPositions.last, inInclusiveRange(0, 36));
    });
  }

  for (final style in [Kick90RackStyle.parallel, Kick90RackStyle.perpendicular]) {
    for (final up in [false, true]) {
      test('$style ${up ? 'up' : 'down'} preserves bend marks and reaches its entry', () {
        final rack = RackState()
          ..setPipeProgressionOffsets([0, 3], sizes: ['1"', '1"'])
          ..setFloorReference(144, fromBox: false, strutToTop: true)
          ..setCalcMode(RackCalcMode.kick90)
          ..setKick90Inputs(stub: 24, height: 6, leg: 48, angle: 30,
              matchBendDistance: 0, gain: 4, takeup: 8, clr: 6.5, pipeOD: 1.163,
              method: b.BendingMethod.notch, style: style);
        addTearDown(rack.dispose);
        final back = up ? rack.floorElevation!.backOfUp90! : rack.floorElevation!.backOfDown90!;
        final entry = up ? 240.0 : 0.0;
        final cuts = RackState.verticalPanelStraightCuts(backOf90: back,
            entryHeight: entry, bentLength: 24, up: up)!;
        final before = rack.allConduits.map((p) => (p.markA, p.markB, p.ol)).toList();
        final saved = rack.captureResult({
          'view': 'kick90', 'kickVerticalTurn': up ? 'up' : 'down',
          'kickTurnArrow': up ? 'left' : 'right', 'panelEntryAboveFloor': '$entry',
        }, panelStraightCuts: cuts);
        final total = 24.0 + cuts.fold(0.0, (sum, cut) => sum + cut);
        rack.addBendSegment('Kick 90', 120, total + 48, stub: total, leg: 48,
            direction: up ? 'up' : 'down', multiplier: 2, savedResult: saved);
        expect(rack.floorElevation!.top, closeTo(entry, 1e-8));
        expect(rack.floorElevation!.bottom, closeTo(entry, 1e-8));
        expect(rack.runSequence.single.stockStickCountAt(0), 1 + cuts.length);
        expect(rack.supportRunLength - rack.supportPositions.last, inInclusiveRange(0, 36));
        final reopened = SavedBendResult.fromJson(saved.toJson());
        expect(reopened.panelStraightCuts, cuts);
        for (var pipe = 0; pipe < before.length; pipe++) {
          expect((reopened.pipes[pipe].markA, reopened.pipes[pipe].markB,
              reopened.pipes[pipe].markC), before[pipe]);
        }
      });
    }
  }

  for (final style in ['Parallel', 'Forward']) {
    for (final up in [false, true]) {
      for (final hasFloorReference in [false, true]) {
        testWidgets('$style ${up ? 'up' : 'down'} without optional destination, floor reference=$hasFloorReference', (tester) async {
          SharedPreferences.setMockInitialValues({});
          tester.view.physicalSize = const Size(430, 1000);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final bender = b.Bender(brand: 'Test 1-inch EMT', conduitSize: '1',
              conduitType: b.ConduitType.emt, clr: 6.5, deduct: 8, gain: 4);
          final source = KickRackHandoff(stub: 24, height: 6, angle: 30, leg: 48,
              markA: b.calculateKick90MarkA(stub: 24, takeUp: 8),
              markB: b.calculateKick90MarkB(stub: 24, kickHeight: 6, angleDeg: 30,
                  gain90: 4, pipeOD: 1.163, clr: 6.5, deduct: 8,
                  method: b.BendingMethod.notch),
              cut: b.calculateKick90CutLength(stub: 24, leg: 48,
                  kickHeight: 6, angleDeg: 30, gain90: 4),
              bender: bender, method: b.BendingMethod.notch);
          final rack = RackState();
          await tester.pumpWidget(MaterialApp(home: ChangeNotifierProvider.value(
            value: rack, child: RackBuilderScreen(initialKick: source,
              initialPipeCount: 2, initialPipeSizes: const ['1"', '1"'],
              initialSpacing: 3, initialSpacingIsC2C: true,
              boxLayoutConduitType: 'EMT'),
          )));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          if (hasFloorReference) rack.setFloorReference(144, fromBox: false, strutToTop: true);
          await tester.pump();
          Future<void> tap(Finder control) async {
            await tester.ensureVisible(control);
            await tester.pump();
            await tester.tap(control);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 350));
          }
          await tap(find.text(style));
          await tap(find.byKey(ValueKey('rack-kick-direction-${up ? 2 : 0}')));
          await tap(find.text('Continue').last);
          expect(find.text('Box / Panel Entry Height (Optional)'), findsNothing);
          expect(find.byKey(const ValueKey('rack-panel-skip')), findsNothing);
          await tap(find.text('Continue').last);
          final originalMarks = rack.allConduits.map((p) => (p.markA, p.markB, p.ol)).toList();
          await tap(find.text('CALCULATE'));
          expect(rack.runSequence, hasLength(1));
          final stage = rack.runSequence.single;
          final saved = stage.savedResult!;
          expect(saved.settings.containsKey('panelEntryAboveFloor'), isFalse);
          expect(saved.panelStraightCuts, isEmpty);
          expect(saved.settings['kickVerticalTurn'], up ? 'up' : 'down');
          for (var pipe = 0; pipe < saved.pipes.length; pipe++) {
            expect((saved.pipes[pipe].markA, saved.pipes[pipe].markB,
                saved.pipes[pipe].markC), originalMarks[pipe]);
          }
          final reopened = SavedBendResult.fromJson(saved.toJson());
          expect(reopened.panelStraightCuts, isEmpty);
          expect(reopened.pipes.map((p) => (p.markA, p.markB, p.markC)).toList(), originalMarks);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 4));
          rack.dispose();
        });
      }
    }
  }
}

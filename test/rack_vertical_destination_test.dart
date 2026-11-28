import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;
import 'package:pipe_and_wire_clean/expanded_rack_view.dart';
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
      for (final skip in [false, true]) {
        testWidgets('$style ${up ? 'up' : 'down'} optional destination skip=$skip', (tester) async {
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
          final missingReference = style == 'Forward' && up && skip;
          if (!missingReference) rack.setFloorReference(144, fromBox: false, strutToTop: true);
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
          final panel = find.text('Box / Panel Entry Height (Optional)');
          expect(panel, findsOneWidget);
          expect(find.byKey(const ValueKey('rack-panel-skip')), findsOneWidget);
          if (missingReference) {
            expect(find.text('Set rack height first'), findsOneWidget);
            await tap(panel);
            await tap(find.text('FT'));
            await tester.tap(find.widgetWithText(InkWell, '1').last);
            await tester.tap(find.widgetWithText(InkWell, '2').last);
            await tester.tap(find.byIcon(Icons.check_circle).last);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 350));
            expect(rack.startingRackAboveFloor, 144);
          }
          final back = up ? rack.floorElevation!.backOfUp90! : rack.floorElevation!.backOfDown90!;
          final entry = up ? 240.0 : 72.0;
          await tap(panel);
          await tap(find.text('FT'));
          for (final digit in (up ? '20' : '6').split('')) {
            await tester.tap(find.widgetWithText(InkWell, digit).last);
          }
          await tester.tap(find.byIcon(Icons.check_circle).last);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          if (skip) await tap(find.byKey(const ValueKey('rack-panel-skip')));
          await tap(find.text('Continue').last);
          final originalMarks = rack.allConduits.map((p) => (p.markA, p.markB, p.ol)).toList();
          await tap(find.text('CALCULATE'));
          expect(rack.runSequence, hasLength(1));
          final stage = rack.runSequence.single;
          final saved = stage.savedResult!;
          expect(saved.settings.containsKey('panelEntryAboveFloor'), !skip);
          final expected = skip ? <double>[] : RackState.verticalPanelStraightCuts(
              backOf90: back, entryHeight: entry, bentLength: 24, up: up)!;
          expect(saved.panelStraightCuts, expected);
          for (var pipe = 0; pipe < saved.pipes.length; pipe++) {
            expect((saved.pipes[pipe].markA, saved.pipes[pipe].markB,
                saved.pipes[pipe].markC), originalMarks[pipe]);
          }
          if (!skip) {
            expect(find.text('Straight Pipe After 90'), findsOneWidget);
            expect(rack.floorElevation!.top, closeTo(entry, 1e-8));
            // A moved terminal support must report its actual gap, including
            // when the user moves it beyond the automatic 36-inch placement.
            final endStation = rack.supportRunLength;
            if (up) rack.updateSupport(rack.supportPositions.length - 1, endStation - 40);
            final boxGap = endStation - rack.supportPositions.last;
            await tap(find.byKey(const ValueKey('rack-result-expand')));
            await tap(find.text('Side'));
            final drawing = find.byKey(const ValueKey('rack-side-run'));
            final render = tester.renderObject<RenderBox>(drawing);
            final recording = TestRecordingCanvas();
            tester.widget<CustomPaint>(drawing).painter!.paint(recording, render.size);
            final boxes = recording.invocations.map((r) => r.invocation).where((call) =>
                call.memberName == #drawRect &&
                (call.positionalArguments[1] as Paint).style == PaintingStyle.stroke);
            expect(boxes, isNotEmpty);
            final box = boxes.last.positionalArguments[0] as Rect;
            final end = Offset(box.center.dx, up ? box.bottom : box.top);
            final total = stage.distanceAfter90!;
            final outgoing = saved.inputs['Kick stub']!;
            expect(total, greaterThan(outgoing));
            expect(end.dy, inInclusiveRange(0, render.size.height));
            final vertical = recording.invocations.map((r) => r.invocation).firstWhere((call) {
              if (call.memberName != #drawLine) return false;
              final from = call.positionalArguments[0] as Offset;
              final to = call.positionalArguments[1] as Offset;
              final paint = call.positionalArguments[2] as Paint;
              return paint.strokeWidth >= 7 && from.dx == to.dx && (to - end).distance < .01;
            });
            final start = vertical.positionalArguments[0] as Offset;
            final extension = saved.panelStraightCuts.last;
            final point = end + (start - end) * (extension / total / 2);
            await tester.tapAt(render.localToGlobal(point));
            await tester.pump();
            expect(find.textContaining('Straight Pipe · ${RackState.inchFmt(extension)}'), findsOneWidget);
            final selected = TestRecordingCanvas();
            tester.widget<CustomPaint>(drawing).painter!.paint(selected, render.size);
            final highlighted = selected.invocations.map((r) => r.invocation).where((call) =>
                call.memberName == #drawLine &&
                (call.positionalArguments[2] as Paint).color.toARGB32() == 0xFF6BE5A7 &&
                (call.positionalArguments[2] as Paint).strokeWidth >= 7).toList();
            expect(highlighted, hasLength(1));
            final highlightedLength = ((highlighted.single.positionalArguments[1] as Offset) -
                (highlighted.single.positionalArguments[0] as Offset)).distance;
            expect(highlightedLength, closeTo((end - start).distance * extension / total, .01));
            final handles = recording.invocations.map((r) => r.invocation).where((call) =>
                call.memberName == #drawCircle &&
                (call.positionalArguments[1] as double) >= 8 &&
                (call.positionalArguments[2] as Paint).color.toARGB32() == 0xB3FFFFFF).toList();
            expect(handles, isNotEmpty);
            await tester.tapAt(render.localToGlobal(handles.last.positionalArguments[0] as Offset));
            await tester.pump();
            expect(find.textContaining('${RackState.inchFmt((boxGap * 4).round() / 4)} to box / panel entry'), findsOneWidget);
            expect(find.textContaining('from previous strut'), findsOneWidget);
            expect(find.textContaining('Over 36" from box'), up ? findsOneWidget : findsNothing);
            final dimension = TestRecordingCanvas();
            tester.widget<CustomPaint>(drawing).painter!.paint(dimension, render.size);
            final gapLines = dimension.invocations.map((r) => r.invocation).where((call) {
              if (call.memberName != #drawLine) return false;
              final a = call.positionalArguments[0] as Offset;
              final b = call.positionalArguments[1] as Offset;
              final ink = call.positionalArguments[2] as Paint;
              return a.dx == b.dx &&
                  ink.color.toARGB32() == (up ? Colors.amber.toARGB32() : 0xFF6BE5A7) &&
                  ((b - a).distance - (end - start).distance * boxGap / total).abs() < .01;
            });
            expect(gapLines, isNotEmpty);
            await tap(find.byTooltip('Close rack view'));
            await tap(find.text('Next Bend'));
            await tap(find.byKey(const ValueKey('rack-back')));
            expect(find.text('Straight Pipe After 90'), findsOneWidget);
            expect(rack.runSequence.single.savedResult!.panelStraightCuts, expected);
          }
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 4));
          rack.dispose();
        });
      }
    }
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/collapsible_tips_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;
import 'package:pipe_and_wire_clean/kick_rack_handoff.dart';
import 'package:pipe_and_wire_clean/kick_90.dart' show Kick90Screen;
import 'package:pipe_and_wire_clean/back_to_back_90_2.dart';
import 'package:pipe_and_wire_clean/bender_starting_point_screen.dart';
import 'package:pipe_and_wire_clean/box_layout_mode.dart' show BoxLayoutModeScreen;
import 'package:pipe_and_wire_clean/offset_starting_point_screen.dart';
import 'package:pipe_and_wire_clean/saddle_bend_screen.dart';
import 'package:pipe_and_wire_clean/rack_builder_11.dart';
import 'package:pipe_and_wire_clean/rack_branches.dart';
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/rack_change_editor.dart';
import 'package:pipe_and_wire_clean/expanded_rack_view.dart';
import 'package:pipe_and_wire_clean/keypad_5.dart' show NumericInputKeypad;
import 'package:pipe_and_wire_clean/bender_picker_dialog.dart';

void main() {
  testWidgets('Rigid Back-to-Back allowances apply to both methods from one tape end', (tester) async {
    SharedPreferences.setMockInitialValues({
      'last_bending_setup_v1': '{"brand":"Greenlee 1818","size":"1.0","type":"rigid"}',
      'rigid_offset_allowances_v1_1.0': ['+3/4|-3/8'],
    });
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: BackToBack90ScreenV2()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    Future<void> tap(String label) async {
      final finder = find.text(label).last;
      await tester.ensureVisible(finder);
      await tester.pump();
      await tester.tap(finder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
    }
    await tap('Use Previous');
    final dynamic state = tester.state(find.byType(BackToBack90ScreenV2));
    state.stub1Ctrl.text = '24';
    state.stub2Ctrl.text = '18';
    state.backToBackDistanceCtrl.text = '40';
    state.calculate();
    await tester.pump();
    List<double> marks() => [state.markAOut, state.markBOut, state.markCOut]
        .map((mark) => RackState.parseInches(mark as String)).toList();
    final push = marks();
    await tap('Reverse Bender');
    final reverse = marks();
    await tester.scrollUntilVisible(find.text('Rigid cut length adjustments'), 150, scrollable: find.byType(Scrollable).first);
    await tap('Rigid cut length adjustments');
    expect(find.text('Stub 1').hitTestable(), findsOneWidget);
    expect(find.text('Stub 2').hitTestable(), findsOneWidget);
    expect(tester.getCenter(find.text('START')).dx,
        lessThan(tester.getCenter(find.text('END')).dx));
    await tap('Use saved allowances');
    await tap('Start +3/4″ / End -3/8″');
    await tap('Apply');
    expect(marks(), [reverse[0] + .75, reverse[1] + .75, reverse[2] + .375]);
    await tap('Push Through');
    expect(marks(), [push[0] + .75, push[1] + .75, push[2] + .375]);
    state.calculate();
    await tester.pump();
    expect(marks(), [push[0] + .75, push[1] + .75, push[2] + .375]);
    await tester.scrollUntilVisible(find.text('Rigid allowances applied · Edit'), 150, scrollable: find.byType(Scrollable).first);
    await tap('Rigid allowances applied · Edit');
    await tap('Clear');
    expect(marks(), push);
    await tap('Rigid cut length adjustments');
    final end = tester.widget<Slider>(find.byKey(const ValueKey('End adjustment')));
    end.onChanged!(-.5);
    await tester.pump();
    await tap('Apply');
    expect(marks(), [push[0], push[1], push[2] - .5]);
    await tap('Reverse Bender');
    expect(marks(), [reverse[0], reverse[1], reverse[2] - .5]);
    expect(state.stub1Ctrl.text, '24');
    expect(state.stub2Ctrl.text, '18');
  });

  testWidgets('Rigid Kick 90 reuses Offset allowances and preserves single tape marks', (tester) async {
    SharedPreferences.setMockInitialValues({
      'last_bending_setup_v1': '{"brand":"Greenlee 1818","size":"1.0","type":"rigid"}',
      'rigid_offset_allowances_v1_1.0': ['+3/4|-3/8'],
    });
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: Kick90Screen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    Future<void> tap(String label) async {
      final finder = find.text(label).last;
      await tester.ensureVisible(finder);
      await tester.pump();
      await tester.tap(finder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
    }
    final dynamic state = tester.state(find.byType(Kick90Screen));
    await tap('Use Previous');
    state.stubCtrl.text = '36';
    state.kickCtrl.text = '8';
    state.angleCtrl.text = '15';
    state.legCtrl.text = '60';
    state.calculate();
    await tester.pump();
    List<double> marks() => [state.markAOut, state.markBOut, state.markCOut]
        .map((mark) => RackState.parseInches(mark as String)).toList();
    final original = marks();
    await tap('Rigid cut length adjustments');
    expect(find.text('Stub end'), findsOneWidget);
    expect(find.text('Leg end'), findsOneWidget);
    expect(tester.getCenter(find.text('START')).dx,
        lessThan(tester.getCenter(find.text('END')).dx));
    await tap('Use saved allowances');
    await tap('Start +3/4″ / End -3/8″');
    await tap('Apply');
    expect(marks(), [original[0] + .75, original[1] + .75, original[2] + .375]);
    expect(find.text('Rigid allowances applied · Edit'), findsOneWidget);
    expect(find.textContaining('Applied · Start'), findsNothing);
    state.calculate();
    await tester.pump();
    expect(marks(), [original[0] + .75, original[1] + .75, original[2] + .375]);
    await tap('Rigid allowances applied · Edit');
    await tap('Clear');
    expect(marks(), original);
    await tap('Rigid cut length adjustments');
    final end = tester.widget<Slider>(find.byKey(const ValueKey('End adjustment')));
    end.onChanged!(-.5);
    await tester.pump();
    await tap('Apply');
    expect(marks(), [original[0], original[1], original[2] - .5]);
    await tester.scrollUntilVisible(find.text('Start New Bend'), 150, scrollable: find.byType(Scrollable).first);
    await tap('Start New Bend');
    expect(find.text('Rigid allowances applied · Edit'), findsNothing);
  });

  test('four 2-inch 555C same-plane kicks match the reported MAX STUB marks', () {
    final rack = RackState()
      ..setPipeProgressionOffsets(
          List.generate(4, (i) => i * 4.197), sizes: List.filled(4, '2"'))
      ..setCalcMode(RackCalcMode.kick90);
    addTearDown(rack.dispose);
    void calculate(double stub) => rack.setKick90Inputs(
      stub: stub, height: 8, angle: 15, leg: 65, matchBendDistance: 0,
      gain: 6.167, takeup: 15.375, clr: 9.25, pipeOD: 2.197,
      method: b.BendingMethod.hook, style: Kick90RackStyle.sameAngleSamePlane,
    );
    calculate(34.3125);
    final maxStub = rack.maximumKickStub()!;
    expect(RackState.inchFmt(maxStub), '34 15/16"');
    calculate(maxStub);
    expect(rack.allConduits.map((p) => [p.markA, p.markB, p.ol]
      .map(RackState.inchFmt).toList()).toList(), [
      ['19 9/16"', '67"', '94 13/16"'],
      ['23 3/4"', '71 3/16"', '103 3/16"'],
      ['27 15/16"', '75 3/8"', '111 5/8"'],
      ['32 1/8"', '79 5/8"', '120"'],
    ]);
    expect(rack.allConduits.last.ol, closeTo(120, 1e-8));
    expect(rack.allConduits.expand(rack.kickBenderFitFindingsFor)
      .where((finding) => finding.code == 'invalid'), isEmpty);
  });

  for (final (size, emtTakeup, rigidTakeup) in [
    ('1/2"', 7.0, 7.5), ('1"', 10.75, 11.0), ('2"', 15.375, 16.125),
  ]) {
    for (final rigid in [false, true]) {
      for (final kick in [false, true]) {
        testWidgets('Classic ${kick ? 'Kick' : 'Back-to-Back'} $size ${rigid ? 'rigid' : 'EMT'} loads verified take-up', (tester) async {
          SharedPreferences.setMockInitialValues({});
          tester.view.physicalSize = const Size(430, 1000);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(MaterialApp(home: kick
              ? const Kick90Screen() : const BackToBack90ScreenV2()));
          Future<void> tap(String text) async {
            final target = find.text(text).last;
            await tester.ensureVisible(target);
            await tester.pump();
            await tester.tap(target);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 350));
          }
          if (rigid) await tap('Rigid');
          await tap('Select Pipe Size');
          await tap(size);
          await tap('Select Bender Brand');
          expect(find.text('Greenlee 555'), findsNothing);
          await tap(b.greenlee555ClassicBrand);
          final dynamic state = tester.state(find.byType(kick
              ? Kick90Screen : BackToBack90ScreenV2));
          expect(RackState.parseInches(state.takeUpCtrl.text), rigid ? rigidTakeup : emtTakeup);
          if (kick) {
            expect(find.text('Setback'), findsOneWidget);
            final field = tester.widget<TextField>(find.byWidgetPredicate(
              (widget) => widget is TextField && widget.controller == state.setbackCtrl,
            ));
            expect(RackState.parseInches(field.controller!.text),
              RackState.parseInches(state.takeUpCtrl.text) -
                  RackState.parseInches(state.gainCtrl.text));
          }
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 4));
        });
      }
    }
  }

  for (final (material, catalogTakeup) in [('EMT', 15.375), ('RMC', 16.125)]) {
    testWidgets('555 $material catalog selection and reset apply to all four pipes', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(430, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final rack = RackState();
      addTearDown(rack.dispose);
      await tester.pumpWidget(MaterialApp(home: ChangeNotifierProvider.value(
        value: rack,
        child: RackBuilderScreen(startFromBoxTransition: true,
          boxLayoutPipeSizes: List.filled(4, '2"'), boxLayoutSpacing: 2,
          boxLayoutConduitType: material),
      )));
      await tester.pump();
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }
      Future<void> select555() async {
        await tap(find.textContaining('Select Bender Brand'));
        await tap(find.text(b.greenlee555ClassicBrand).last);
        final dynamic state = tester.state(find.byType(RackBuilderScreen));
        expect(state.takeUpCtl.text, RackState.inchFmt(catalogTakeup));
        expect(rack.allConduits, hasLength(4));
        expect(rack.allConduits.map((p) => p.benderTakeup), everyElement(catalogTakeup));
      }
      await select555();
      await tap(find.byKey(const ValueKey('rack-reset-2. BENDER & CONDUIT SIZE')));
      final dynamic state = tester.state(find.byType(RackBuilderScreen));
      expect(state.takeUpCtl.text, isEmpty);
      expect(state.radiusCtl.text, isEmpty);
      expect(rack.allConduits.map((p) => p.benderTakeup), everyElement(isNull));
      expect(rack.allConduits.map((p) => p.benderCLR), everyElement(isNull));
      await select555();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
    });
  }

  Future<void> startStrutPlacement(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('rack-strut-menu')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byKey(const ValueKey('rack-add-strut')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }

  Future<void> expectResultActions(WidgetTester tester) async {
    final next = find.byKey(const ValueKey('rack-result-next-bend'));
    final export = find.byKey(const ValueKey('rack-result-export-box-layout'));
    final expand = find.byKey(const ValueKey('rack-result-expand'));
    await tester.ensureVisible(export);
    expect(tester.getCenter(next).dx, lessThan(tester.getCenter(export).dx));
    expect(tester.getCenter(export).dx, lessThan(tester.getCenter(expand).dx));
    expect(tester.getCenter(next).dy, tester.getCenter(export).dy);
    expect(tester.getCenter(export).dy, tester.getCenter(expand).dy);
    expect(tester.getSize(next), tester.getSize(export));
    expect(tester.getSize(export), tester.getSize(expand));
    expect(find.text('EXPORT TO BOX LAYOUT (Optional)'), findsNothing);
  }

  for (final rolling in [false, true]) {
    testWidgets('Offset results use the shared bottom actions (rolling: $rolling)',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(430, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final rack = RackState();
      addTearDown(rack.dispose);
      await tester.pumpWidget(MaterialApp(home: ChangeNotifierProvider.value(
        value: rack,
        child: RackBuilderScreen(
          startInOffsetMode: !rolling, startInRollingOffsetMode: rolling,
          initialDirection: -1, initialDistance: 30, initialOffsetHeight: 6,
          initialHorizontalRoll: 4, initialOverallLength: 72, initialAngle: 30,
          initialPipeCount: 2, initialPipeSizes: const ['1"', '1"'],
        ),
      )));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await expectResultActions(tester);
      final picture = find.byKey(const ValueKey('rack-result-picture'));
      final expand = find.byKey(const ValueKey('rack-result-expand'));
      expect(tester.getTopLeft(expand).dy, greaterThan(tester.getBottomLeft(picture).dy));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
    });
  }

  testWidgets('A straight after Change Plane Match Bend keeps the next 90 on the wall',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rack = RackState()
      ..setPipeProgressionOffsets([0, 4.197, 8.394], sizes: List.filled(3, '2"'))
      ..setCalcMode(RackCalcMode.kick90)
      ..setKick90Inputs(
        stub: 50.3125, height: 12, angle: 30, leg: 60, matchBendDistance: 24,
        gain: 6.176, takeup: 13.375, clr: 9.25, pipeOD: 2.197,
        method: b.BendingMethod.hook, style: Kick90RackStyle.sameStart,
      );
    addTearDown(rack.dispose);
    rack.addBendSegment('Kick 90', 120, 110.3125,
        stub: 50.3125, leg: 60, direction: 'left', multiplier: 3,
        savedResult: rack.captureResult({'view': 'kick90', 'kickVertical': 'up'}));
    final branch = RackBranch(name: 'Rack', rack: rack, spacing: 2,
        centerToCenter: false, conduitType: 'EMT', benders: {}, strutLength: 14);
    await tester.pumpWidget(MaterialApp(home: ChangeNotifierProvider.value(
      value: rack, child: RackBuilderScreen(branch: branch),
    )));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final add = find.text('ADD');
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pump();
    expect(rack.runSequence.last.type, RunSegmentType.straight);
    expect(rack.runSequence.last.length, 120);
    final nineties = find.text('90s');
    await tester.ensureVisible(nineties);
    await tester.tap(nineties);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const ValueKey('rack-90-left')), findsNothing);
    expect(find.byKey(const ValueKey('rack-90-right')), findsNothing);
    expect(find.byKey(const ValueKey('rack-90-up')), findsOneWidget);
    expect(find.byKey(const ValueKey('rack-90-down')), findsOneWidget);
    expect(rack.parallel90OnWall, isTrue);
    expect(rack.parallel90WallFeedDirection, 'left');
    expect(find.byType(SimpleDialog), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });

  for (final useCenters in [false, true]) {
    testWidgets('Rack setup requires the floor reference after spacing (centers: $useCenters)',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = Size(360, useCenters ? 1000 : 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final rack = RackState();
      addTearDown(rack.dispose);
      await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
        return Scaffold(body: TextButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => ChangeNotifierProvider.value(
              value: rack, child: const RackBuilderScreen(),
            ),
          )),
          child: const Text('Open Rack Builder'),
        ));
      })));
      await tester.tap(find.text('Open Rack Builder'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('Show tips'));
      await tester.pump();
      expect(find.textContaining('Tap the keypad checkmark after each entry'), findsOneWidget);
      await tester.tap(find.text('Hide tips'));
      await tester.pump();
      const guideGreen = Color(0xFF4CAF50);
      Color inputBorder(String label) {
        final row = find.ancestor(of: find.text(label), matching: find.byType(Row)).first;
        final input = find.descendant(of: row, matching: find.byWidgetPredicate(
          (widget) => widget is Container && widget.constraints?.maxWidth == 92 &&
              widget.decoration is BoxDecoration,
        ));
        final decoration = tester.widget<Container>(input).decoration! as BoxDecoration;
        return (decoration.border! as Border).top.color;
      }
      expect(inputBorder('Pipe Count'), guideGreen);
      await tester.tap(find.text('Pipe Count'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '6').last);
      await tester.tap(find.byIcon(Icons.check_circle).last);
      await tester.pump();
      expect(inputBorder('Default Pipe Size (Temporary)'), guideGreen);
      final floor = find.text('Finished floor to strut');
      expect(tester.getTopLeft(find.text('Pipe Count')).dy,
          lessThan(tester.getTopLeft(find.text('EMT')).dy));
      expect(tester.getTopLeft(find.text('EMT')).dy,
          lessThan(tester.getTopLeft(find.text('Default Pipe Size (Temporary)')).dy));
      expect(tester.getTopLeft(find.text('Default Pipe Size (Temporary)')).dy,
          lessThan(tester.getTopLeft(find.text('Space Between')).dy));
      expect(tester.getTopLeft(find.text('Center to Center')).dy,
          lessThan(tester.getTopLeft(floor).dy));
      expect(find.text('Skip height and continue'), findsNothing);
      final sizePicker = find.byType(PopupMenuButton<String>);
      await tester.ensureVisible(sizePicker);
      await tester.tap(sizePicker);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.widgetWithText(PopupMenuItem<String>, '2"'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      final spaceBetween = find.text('Space Between');
      final spacingCard = find.ancestor(of: spaceBetween,
          matching: find.byWidgetPredicate((widget) =>
              widget is Container && widget.decoration is BoxDecoration &&
              (widget.decoration! as BoxDecoration).borderRadius == BorderRadius.circular(12)))
          .first;
      final spacingDecoration = tester.widget<Container>(spacingCard).decoration! as BoxDecoration;
      expect((spacingDecoration.border! as Border).top.color, guideGreen);
      if (useCenters) {
        final centers = find.text('Center to Center');
        await tester.ensureVisible(centers);
        await tester.tap(centers);
        await tester.pump();
      }
      await tester.tap(find.widgetWithText(InkWell, useCenters ? '4' : '2').last);
      await tester.tap(find.byIcon(Icons.check_circle).last);
      await tester.pump();
      expect(rack.centerToCenterSpacing, useCenters ? 4 : 2);
      expect(inputBorder('Finished floor to strut'), guideGreen);
      expect(find.text('Continue').hitTestable(), findsNothing);
      expect(find.text('Skip height and continue'), findsNothing);
      expect(find.text('FT'), findsOneWidget);
      expect(floor.hitTestable(), findsOneWidget);
      await tester.tap(find.byIcon(Icons.check_circle).last);
      await tester.pump();
      expect(rack.startingRackAboveFloor, isNull);
      expect(find.text('Continue').hitTestable(), findsNothing);
      expect(find.text('FT'), findsOneWidget);
      for (final edge in ['TOP', 'BOT']) {
        expect(tester.widget<Text>(find.text(edge)).style!.color, Colors.white);
      }
      await tester.tap(find.text('BOT'));
      await tester.pump();
      await tester.pump();
      expect(rack.floorStrutToTop, isFalse);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Finished floor to strut'), findsOneWidget);
      final keypad = find.byType(NumericInputKeypad);
      expect(tester.getSize(keypad).width, 360);
      expect(find.text('22.5°'), findsOneWidget);
      expect(find.text('10°'), findsNothing);
      expect(find.text('15°'), findsNothing);
      expect(tester.widget<NumericInputKeypad>(keypad).selectedUnit, 'FT');
      expect(tester.getCenter(find.text('FT')).dx,
          lessThan(tester.getCenter(find.text('IN')).dx));
      expect(find.text("0'"), findsOneWidget);
      await tester.tap(find.widgetWithText(InkWell, '1').last);
      await tester.tap(find.widgetWithText(InkWell, '2').last);
      await tester.tap(find.text('IN'));
      await tester.pump();
      expect(find.text('12\' 0"'), findsOneWidget);
      await tester.tap(find.widgetWithText(InkWell, '4').last);
      await tester.tap(find.text('1/2'));
      await tester.pump();
      expect(find.text('12\' 4 1/2"'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.check_circle).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(keypad, findsNothing);
      expect(rack.startingRackAboveFloor, 148.5);
      expect(find.text('Continue').hitTestable(), findsOneWidget);
      expect(find.text('Skip height and continue'), findsNothing);
      await tester.tap(find.text('TOP'));
      await tester.pump();
      await tester.pump();
      expect(rack.startingRackAboveFloor, 150.125);
      expect(find.text('12\' 6 1/8"'), findsOneWidget);
      await tester.tap(find.text('12\' 6 1/8"'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      for (final key in ['1', '2']) {
        await tester.tap(find.widgetWithText(InkWell, key).last);
      }
      await tester.pump();

      final next = find.ancestor(
          of: find.text('Continue'), matching: find.byType(Container)).first;
      final floorRow = find.ancestor(of: floor, matching: find.byType(Container)).first;
      final nextDecoration = tester.widget<Container>(next).decoration! as BoxDecoration;
      expect((nextDecoration.border! as Border).top.color, const Color(0xFF8C8C8C));
      expect(tester.getTopLeft(next).dy - tester.getBottomLeft(floorRow).dy, 8);
      expect(tester.getBottomLeft(next).dy, lessThan(tester.getTopLeft(keypad).dy));
      expect(find.text('Continue').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('CONTINUE'), findsOneWidget);
      expect(rack.startingRackAboveFloor, 144);
      await tester.tap(find.byKey(const ValueKey('rack-back')));
      await tester.pump();
      expect(find.text('Pipe Count'), findsOneWidget);
      expect(find.text('Space Between'), findsOneWidget);
      expect(find.text('12\''), findsOneWidget);

      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('CONTINUE'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Pipe Count'), findsOneWidget);
      expect(find.text('Open Rack Builder'), findsNothing);
    });
  }

  testWidgets('Side follows the starting 90, two straights, and a rolling offset',
      (tester) async {
    tester.view.physicalSize = const Size(430, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rack = RackState()
      ..setIsFromBox(true)
      ..addBendSegment('90 Up from Box', 90, 110, stub: 60, leg: 54)
      ..setIsFromBox(false)
      ..addStraightSegment(80)
      ..addStraightSegment(60)
      ..setCalcMode(RackCalcMode.rollingOffset)
      ..setOffsetDirection(1)
      ..setRollingOffsetInputs(
        distanceToObstruction: 30,
        verticalOffset: 6,
        horizontalOffset: 4,
        overallLengthValue: 72,
        bendAngleValue: 30,
      );
    rack.addBendSegment('Rolling Offset', 60, 72,
        savedResult: rack.captureResult({'view': 'offset'}));
    addTearDown(rack.dispose);
    await tester.pumpWidget(MaterialApp(
      home: ExpandedRackView(rack: rack, strutLength: 12),
    ));
    await tester.tap(find.text('Side'));
    await tester.pump();
    expect(find.textContaining('90 Up from Box · Back of 90 60"'), findsOneWidget);
    final canvas = tester.renderObject<RenderBox>(
        find.byKey(const ValueKey('rack-side-run')));
    final scale = math.min((canvas.size.width - 40) / 290,
        (canvas.size.height - 40) / 90);
    final boxShift = math.max(0.0, 33 * scale + 66 - canvas.size.height / 2);
    Future<void> tapElevation(double x, double y) async {
      await tester.tapAt(canvas.localToGlobal(Offset(
        canvas.size.width / 2 + (x + 133) * scale,
        canvas.size.height / 2 + (y + 33) * scale - boxShift,
      )));
      await tester.pump();
    }

    await tapElevation(-160, -60);
    expect(find.text('Straight piece · 60"'), findsOneWidget);
    await tapElevation(-247, -66);
    expect(find.textContaining('Stage 4 · Rolling Offset'), findsOneWidget);
    expect(find.textContaining('Rise 6" · 4" right'), findsOneWidget);
    final viewer = tester.widget<InteractiveViewer>(
        find.byKey(const ValueKey('rack-side-viewport')));
    await tester.tap(find.text('Detail'));
    await tester.pump();
    expect(viewer.transformationController!.value.getMaxScaleOnAxis(), greaterThan(1));
    await tester.tap(find.text('Fit All'));
    await tester.pump();
    expect(viewer.transformationController!.value.getMaxScaleOnAxis(), 1);
  });

  testWidgets('Rack 90 measures inside and outside pipes and traces the outer elbow',
      (tester) async {
    tester.view.physicalSize = const Size(430, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rack = RackState()
      ..setPipeProgressionOffsets([0, 4], sizes: ['1"', '1"'])
      ..addStraightSegment(80, multiplier: 2)
      ..setCalcMode(RackCalcMode.parallel90)
      ..setParallel90Direction('right')
      ..setStubLength(28)
      ..setLegLength(65.4375);
    addTearDown(rack.dispose);
    for (final pipe in rack.allConduits) {
      pipe.benderCLR = 10;
    }
    rack.addBendSegment('90° Rack', 90, 90, multiplier: 2,
        stub: 28, leg: 65.4375, direction: 'right',
        savedResult: rack.captureResult({'view': 'parallel90'}));
    while (rack.supportPositions.isNotEmpty) {
      rack.removeSupport(0);
    }
    rack
      ..addPlannedSupport(84)
      ..addPlannedSupport(132);
    await tester.pumpWidget(MaterialApp(
      home: ExpandedRackView(rack: rack, strutLength: 12),
    ));
    final canvas = tester.renderObject<RenderBox>(find.descendant(
      of: find.byType(InteractiveViewer), matching: find.byType(CustomPaint),
    ));
    final scale = math.min((canvas.size.width - 32) / 134,
        (canvas.size.height - 32) / 91.4375);
    Future<void> tapPlan(double x, double y,
        {double screenX = 0, double screenY = 0}) async {
      await tester.tapAt(canvas.localToGlobal(Offset(
        canvas.size.width / 2 + (x + 55) * scale + screenX,
        canvas.size.height / 2 + (y + 33.71875) * scale + screenY,
      )));
      await tester.pump();
    }

    expect(find.text('Hold a strut dot to move it'), findsOneWidget);
    await tapPlan(-96, 2, screenY: 7);
    expect(find.byTooltip('Add strut'), findsNothing);
    expect(find.textContaining('Inside pipe · In 28" · Out 65 1/2"'), findsOneWidget);
    await tapPlan(-96, 2);
    expect(find.textContaining('Outside pipe · In 32" · Out 69 1/2"'), findsOneWidget);
    await tapPlan(-104, -26, screenX: 13);
    expect(find.textContaining('51 3/4" along outside pipe from previous strut'),
        findsOneWidget);

    await tapPlan(-103, 10);
    expect(find.byTooltip('Add strut'), findsNothing);
    expect(rack.supportPositions, hasLength(2));
    await startStrutPlacement(tester);
    await tester.pump();
    await tapPlan(-103, 10);
    await tester.pump();
    expect(rack.supportPositions, hasLength(3));
    expect(rack.supportPositions[1], inInclusiveRange(90, 103));
    expect(find.byTooltip('Remove strut'), findsNothing);
  });

  for (final (samePlane, direction) in [
    (true, 'left'), (true, 'right'), (false, 'left'), (false, 'right'),
  ]) {
    for (final vertical in ['up', 'down']) {
      testWidgets('${samePlane ? "Same-plane" : "Change-plane"} Match Bend maps '
          '$vertical $direction marks and dots',
          (tester) async {
        tester.view.physicalSize = const Size(430, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final rack = RackState()
          ..setPipeProgressionOffsets([0, 3, 6], sizes: List.filled(3, '1"'))
          ..setCalcMode(RackCalcMode.kick90)
          ..setKick90Inputs(stub: 40, height: 6, angle: 30, leg: 60,
            matchBendDistance: 18, gain: 3, takeup: 8, clr: 8,
            pipeOD: 1.163, method: b.BendingMethod.centerline,
            style: samePlane
                ? Kick90RackStyle.sameStartSamePlane : Kick90RackStyle.sameStart);
        addTearDown(rack.dispose);
        final saved = rack.captureResult({
          'view': 'kick90', 'style': samePlane ? '90 → Match Bend 2' : '90 → Match Bend',
          'kickDirection': direction, 'kickVertical': vertical,
          'method': 'Centerline', 'spacingMode': 'Center to center',
          'enteredSpacing': '3"',
        });
        await tester.pumpWidget(MaterialApp(home: ChangeNotifierProvider.value(
          value: rack, child: RackBuilderScreen(savedResult: saved),
        )));
        await tester.pump();
        for (var index = 0; index < 3; index++) {
          final pipe = find.widgetWithText(ChoiceChip, 'Pipe ${index + 1}');
          await tester.ensureVisible(pipe);
          await tester.tap(pipe);
          await tester.pump();
          expect(rack.current.markA, 32 + index * 3);
          expect(find.text(RackState.inchFmt(rack.current.markA)), findsWidgets);
          final slot = samePlane || vertical == 'up' ? 2 - index : index;
          final dot = tester.widget<Container>(
            find.byKey(ValueKey('rack-result-photo-dot-$slot')));
          expect((dot.decoration as BoxDecoration).color,
              const Color(0xFFE53935));
        }
        if (!samePlane) {
          final top = find.byKey(const ValueKey('rack-result-photo-dot-0'));
          final bottom = find.byKey(const ValueKey('rack-result-photo-dot-2'));
          expect(tester.getCenter(top).dy, lessThan(tester.getCenter(bottom).dy));
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('Same Angle 2 traces the outside pipe between struts',
      (tester) async {
    final rack = RackState()
      ..setPipeProgressionOffsets([0, 4], sizes: ['1"', '1"'])
      ..setCalcMode(RackCalcMode.kick90)
      ..setKick90Inputs(
        stub: 21, height: 12, angle: 30, leg: 60, matchBendDistance: 0,
        gain: 3, takeup: 8, clr: 8, pipeOD: 1.163,
        method: b.BendingMethod.centerline,
        style: Kick90RackStyle.sameAngleSamePlane,
      );
    addTearDown(rack.dispose);
    rack.addBendSegment('Kick 90', 120, 81, stub: 21, leg: 60,
        direction: 'left', multiplier: 2,
        savedResult: rack.captureResult({'view': 'kick90', 'kickVertical': 'up'}));
    while (rack.supportPositions.isNotEmpty) {
      rack.removeSupport(0);
    }
    rack..addPlannedSupport(36)..addPlannedSupport(77);
    await tester.pumpWidget(MaterialApp(
      home: ExpandedRackView(rack: rack, strutLength: 12),
    ));
    final viewport = find.byType(InteractiveViewer);
    final drawing = find.descendant(of: viewport, matching: find.byType(CustomPaint));
    final initialSize = tester.getSize(drawing);
    TestRecordingCanvas paintRack() {
      final recording = TestRecordingCanvas();
      tester.widget<CustomPaint>(drawing).painter!.paint(recording, tester.getSize(drawing));
      return recording;
    }
    final handle = paintRack().invocations.where((record) {
      final call = record.invocation;
      return call.memberName == #drawCircle &&
          (call.positionalArguments[2] as Paint).color.toARGB32() == 0xFFB4C3D1;
    }).last.invocation.positionalArguments.first as Offset;
    await tester.tapAt(tester.renderObject<RenderBox>(drawing).localToGlobal(handle));
    await tester.pump();
    expect(find.textContaining('48 3/4" along outside pipe from previous strut'),
        findsOneWidget);
    final trace = paintRack().invocations.singleWhere((record) {
      final call = record.invocation;
      return call.memberName == #drawPath &&
          (call.positionalArguments[1] as Paint).color.toARGB32() == 0xFF6BE5A7;
    }).invocation.positionalArguments.first as Path;
    expect(trace.computeMetrics().length, greaterThanOrEqualTo(3));
    final pipeBounds = paintRack().invocations.map((record) => record.invocation)
        .where((call) => call.memberName == #drawPath &&
            (call.positionalArguments[1] as Paint).color.toARGB32() == 0xFFD2DEE7)
        .map((call) => (call.positionalArguments[0] as Path).getBounds())
        .reduce((a, b) => a.expandToInclude(b));
    final guideBounds = trace.getBounds();
    expect(guideBounds.left < pipeBounds.left - 1 ||
        guideBounds.top < pipeBounds.top - 1 ||
        guideBounds.right > pipeBounds.right + 1 ||
        guideBounds.bottom > pipeBounds.bottom + 1, isTrue,
        reason: 'The green guide must sit outside the conduit curves.');

    final controller = tester.widget<InteractiveViewer>(viewport).transformationController!;
    controller.value = Matrix4.diagonal3Values(3, 3, 1)
      ..setTranslationRaw(-10000, 0, 0);
    await tester.pump();
    expect(find.byTooltip('Remove strut'), findsNothing);
    expect(tester.getSize(drawing), initialSize);
    expect(tester.takeException(), isNull);
  });

  for (final style in [
    Kick90RackStyle.sameAngle,
    Kick90RackStyle.sameAngleSamePlane,
    Kick90RackStyle.sameStart,
    Kick90RackStyle.sameStartSamePlane,
  ]) {
    testWidgets('Expanded Kick 90 dimensions follow the selected pipe ($style)',
        (tester) async {
      tester.view.physicalSize = const Size(430, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final rack = RackState()
        ..setPipeProgressionOffsets([0, 4], sizes: ['1"', '1"'])
        ..setCalcMode(RackCalcMode.kick90)
        ..setKick90Inputs(
          stub: 21, height: 12, angle: 30, leg: 60, matchBendDistance: 24,
          gain: 3, takeup: 8, clr: 7, pipeOD: 1.163,
          method: b.BendingMethod.centerline, style: style,
        );
      addTearDown(rack.dispose);
      rack.addBendSegment('Kick 90', 120, 81,
          stub: 21, leg: 60, direction: 'left', multiplier: 2,
          savedResult: rack.captureResult({'view': 'kick90'}));
      while (rack.supportPositions.isNotEmpty) {
        rack.removeSupport(0);
      }
      await tester.pumpWidget(MaterialApp(
        home: ExpandedRackView(rack: rack, strutLength: 12),
      ));
      await tester.tap(find.text('Fit All'));
      await tester.pump();
      final canvas = tester.renderObject<RenderBox>(find.descendant(
        of: find.byType(InteractiveViewer),
        matching: find.byType(CustomPaint),
      ));
      final scale = math.min((canvas.size.width - 64) / 84,
          (canvas.size.height - 64) / 45);
      final outerPipe = canvas.localToGlobal(
          canvas.size.center(Offset(0, (-2 - 10.5) * scale)));
      await tester.tapAt(outerPipe);
      await tester.pump();
      expect(find.textContaining('Inside pipe (Pipe 1) · Leg 60" · Stub 21"'),
          findsOneWidget);
      await tester.tapAt(outerPipe);
      await tester.pump();
      final outerLeg = switch (style) {
        Kick90RackStyle.sameAngleSamePlane || Kick90RackStyle.sameStartSamePlane => 64,
        _ => 60,
      };
      expect(find.textContaining('Pipe 2 · Leg $outerLeg" · Stub 25"'),
          findsOneWidget);
      rack.addPlannedSupport(72);
      await tester.tapAt(outerPipe);
      await tester.pump();
      final drawing = find.descendant(
          of: find.byType(InteractiveViewer),
          matching: find.byType(CustomPaint));
      final recording = TestRecordingCanvas();
      tester.widget<CustomPaint>(drawing).painter!.paint(
          recording, tester.getSize(drawing));
      final calls = recording.invocations.map((item) => item.invocation).toList();
      final strut = calls.lastIndexWhere((call) =>
          call.memberName == #drawCircle &&
          (call.positionalArguments[2] as Paint).color.toARGB32() == 0xFF344552);
      expect(strut, greaterThanOrEqualTo(0));
      expect(calls.skip(strut + 1).map((call) => call.memberName),
          [#drawRect, #drawParagraph]);
    });
  }

  for (final direction in ['up', 'down']) {
    testWidgets('Side shows a Kick 90 sloping $direction into the turn',
        (tester) async {
      tester.view.physicalSize = const Size(430, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final rack = RackState()
        ..setPipeProgressionOffsets([0], sizes: ['1"'])
        ..setCalcMode(RackCalcMode.kick90)
        ..setKick90Inputs(
          stub: 21, height: 18, angle: 45, leg: 60, matchBendDistance: 0,
          gain: 3, takeup: 8, clr: 7, pipeOD: 1.163,
          method: b.BendingMethod.centerline, style: Kick90RackStyle.sameAngleSamePlane,
        );
      addTearDown(rack.dispose);
      rack.addBendSegment('Kick 90', 135, 81,
          stub: 21, leg: 60, direction: 'left',
          savedResult: rack.captureResult({
            'view': 'kick90',
            'kickVertical': direction,
          }));
      expect(rack.supportRunLength, 81);
      while (rack.supportPositions.isNotEmpty) {
        rack.removeSupport(0);
      }
      await tester.pumpWidget(MaterialApp(
        home: ExpandedRackView(rack: rack, strutLength: 12, startInSideView: true),
      ));
      final canvas = tester.renderObject<RenderBox>(
          find.byKey(const ValueKey('rack-side-run')));
      final scale = math.min((canvas.size.width - 40) / 105,
          (canvas.size.height - 40) / 42);
      final sign = direction == 'up' ? -1 : 1;
      Offset point(double station, double elevation) => canvas.localToGlobal(
          canvas.size.center(Offset((40.5 - station) * scale,
              (elevation - sign * 9) * scale)));
      await tester.tapAt(point(51, sign * 9));
      await tester.pump();
      expect(find.textContaining('Kick 45° · ${direction == 'up' ? 'Rise' : 'Drop'} 18"'),
          findsOneWidget);
      final drawing = find.byKey(const ValueKey('rack-side-run'));
      final recording = TestRecordingCanvas();
      tester.widget<CustomPaint>(drawing).painter!.paint(recording, canvas.size);
      final label = recording.invocations.singleWhere((record) =>
          record.invocation.memberName == #drawParagraph);
      final origin = label.invocation.positionalArguments[1] as Offset;
      final topOfSlope = canvas.globalToLocal(point(51, sign < 0 ? -18 : 0)).dy;
      expect(origin.dy, lessThan(topOfSlope - 20));
      await tester.tapAt(point(74, sign * 18));
      await tester.pump();
      expect(find.textContaining('Kick 45° · ${direction == 'up' ? 'Rise' : 'Drop'} 18"'),
          findsOneWidget);
    });
  }

  for (final direction in ['left', 'right']) {
    testWidgets('Top shows a $direction Forward kick before a vertical 90', (tester) async {
      tester.view.physicalSize = const Size(430, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final rack = RackState()
        ..setPipeProgressionOffsets([0], sizes: ['1"'])
        ..setCalcMode(RackCalcMode.kick90)
        ..setKick90Inputs(
          stub: 21, height: 18, angle: 45, leg: 60, matchBendDistance: 0,
          gain: 3, takeup: 8, clr: 7, pipeOD: 1.163,
          method: b.BendingMethod.centerline, style: Kick90RackStyle.perpendicular,
        );
      addTearDown(rack.dispose);
      rack.addBendSegment('Kick 90', 135, 81,
          stub: 21, leg: 60, direction: direction == 'left' ? 'up' : 'down',
          savedResult: rack.captureResult({
            'view': 'kick90',
            'kickDirection': direction,
          }));
      while (rack.supportPositions.isNotEmpty) {
        rack.removeSupport(0);
      }
      await tester.pumpWidget(MaterialApp(
        home: ExpandedRackView(rack: rack, strutLength: 12),
      ));
      await tester.tap(find.text('Fit All'));
      await tester.pump();
      final canvas = tester.renderObject<RenderBox>(find.descendant(
        of: find.byType(InteractiveViewer),
        matching: find.byType(CustomPaint),
      ));
      final scale = math.min((canvas.size.width - 64) / 84,
          (canvas.size.height - 64) / 42);
      final lateral = direction == 'left' ? 1 : -1;
      await tester.tapAt(canvas.localToGlobal(
          canvas.size.center(Offset(-24 * scale, 3 * lateral * scale))));
      await tester.pump();
      expect(find.textContaining('Kick 45° · 18" $direction'), findsOneWidget);
      await tester.tap(find.text('Side'));
      await tester.pump();
      final side = tester.renderObject<RenderBox>(
          find.byKey(const ValueKey('rack-side-run')));
      final sideScale = math.min((side.size.width - 40) / 84,
          (side.size.height - 40) / 45);
      final vertical = direction == 'left' ? 'up' : 'down';
      final sign = vertical == 'up' ? -1 : 1;
      // Tap halfway along the vertical stub, clear of the horizontal leg.
      await tester.tapAt(side.localToGlobal(
          side.size.center(Offset(-30 * sideScale, sign * 4 * sideScale))));
      await tester.pump();
      expect(find.textContaining('90° $vertical'), findsOneWidget);
    });
  }

  for (final kickDirection in ['right', 'left']) {
    for (final (turn, style) in [
      ('down', Kick90RackStyle.parallel),
      ('up', Kick90RackStyle.parallel),
      ('down', Kick90RackStyle.perpendicular),
      ('up', Kick90RackStyle.perpendicular),
    ]) {
      testWidgets('Six ${style.name} outlets for $kickDirection kick and 90 $turn',
          (tester) async {
        final rack = RackState()
          ..setPipeProgressionOffsets([0, 2, 4, 6, 8, 10], sizes: List.filled(6, '1"'))
          ..setCalcMode(RackCalcMode.kick90)
          ..setKick90Inputs(
            stub: 21, height: 18, angle: 30, leg: 60, matchBendDistance: 0,
            gain: 3, takeup: 8, clr: 7, pipeOD: 1.163,
            method: b.BendingMethod.centerline, style: style,
          );
        addTearDown(rack.dispose);
        rack.addBendSegment('Kick 90', 120, 81,
            stub: 21, leg: 60, direction: turn, multiplier: 6,
            savedResult: rack.captureResult({
              'view': 'kick90',
              'kickDirection': kickDirection,
            }));
        while (rack.supportPositions.isNotEmpty) {
          rack.removeSupport(0);
        }
        await tester.pumpWidget(MaterialApp(
          home: ExpandedRackView(rack: rack, strutLength: 12),
        ));
        final drawing = find.descendant(
            of: find.byType(InteractiveViewer), matching: find.byType(CustomPaint));
        final render = tester.renderObject<RenderBox>(drawing);
        final recording = TestRecordingCanvas();
        tester.widget<CustomPaint>(drawing).painter!.paint(recording, render.size);
        final pipeLines = recording.invocations
            .map((record) => record.invocation)
            .where((call) => call.memberName == #drawLine &&
                (call.positionalArguments[2] as Paint).color.toARGB32() ==
                    0xFFD2DEE7)
            .toList();
        expect(pipeLines, hasLength(12));
        final starts = pipeLines.take(6)
            .map((call) => call.positionalArguments[0] as Offset).toList();
        final kicked = pipeLines.skip(6).toList();
        final ends = kicked
            .map((call) => call.positionalArguments[1] as Offset).toList();
        final side = kickDirection == 'left' ? 1 : -1;
        final isParallel = style == Kick90RackStyle.parallel;
        final bendStarts = kicked
            .map((call) => call.positionalArguments[0] as Offset).toList();
        for (var i = 0; i < ends.length; i++) {
          if (isParallel) {
            expect(ends[i].dy, closeTo(ends.first.dy, 1e-8));
          } else {
            expect(ends[i].dx, closeTo(ends.first.dx, 1e-8));
            if (i > 0) {
              expect(bendStarts[i].dx, closeTo(bendStarts[i - 1].dx, 1e-8));
            }
          }
          expect((ends[i].dy - starts[i].dy) * side, greaterThan(0));
          final slope = ends[i] - (kicked[i].positionalArguments.first as Offset);
          expect(slope.dy / slope.dx, closeTo(-side * math.tan(math.pi / 6), 1e-8));
          if (i > 0) {
            final spacing = (starts[i].dy - starts[i - 1].dy).abs();
            if (isParallel) {
              expect((ends[i].dx - ends[i - 1].dx).abs(),
                  closeTo(2 * spacing, 1e-8));
            } else {
              expect((ends[i].dy - ends[i - 1].dy).abs(),
                  closeTo(spacing, 1e-8));
            }
          }
        }
        await tester.tap(find.text('Side'));
        await tester.pump();
        final elevation = find.byKey(const ValueKey('rack-side-run'));
        final elevationPaint = TestRecordingCanvas();
        tester.widget<CustomPaint>(elevation).painter!.paint(
            elevationPaint, tester.getSize(elevation));
        final outlet = elevationPaint.invocations
            .map((record) => record.invocation)
            .lastWhere((call) => call.memberName == #drawLine &&
                (call.positionalArguments[2] as Paint).color.toARGB32() ==
                    0xFFD2DEE7);
        final outletVector = (outlet.positionalArguments[1] as Offset) -
            (outlet.positionalArguments[0] as Offset);
        expect(outletVector.dx, closeTo(0, 1e-8));
        expect(outletVector.dy * (turn == 'up' ? -1 : 1), greaterThan(0));
      });
    }
  }

  for (final turn in ['left', 'right']) {
    for (final (kick, matchBend) in [
      ('up', false), ('down', false), ('up', true), ('down', true),
    ]) {
      final name = matchBend ? 'Match Bend' : 'Same Angle';
      testWidgets('$name $kick and $turn stacks six outlets in Side',
          (tester) async {
        final rack = RackState()
          ..setPipeProgressionOffsets([0, 2, 4, 6, 8, 10], sizes: List.filled(6, '2"'))
          ..setCalcMode(RackCalcMode.kick90)
          ..setKick90Inputs(
            stub: 21, height: 18, angle: 30, leg: 42,
            matchBendDistance: matchBend ? 24 : 0,
            gain: 3, takeup: 13, clr: 10, pipeOD: 2.197,
            method: b.BendingMethod.centerline, style: matchBend
                ? Kick90RackStyle.sameStart : Kick90RackStyle.sameAngle,
          );
        addTearDown(rack.dispose);
        // Exercise the previously saved arrow format as well as new stages.
        final legacy = turn == 'right';
        rack.addBendSegment('Kick 90', 120, 63,
            stub: 21, leg: 42, direction: legacy ? 'down' : turn, multiplier: 6,
            savedResult: rack.captureResult({
              'view': 'kick90',
              'kickVertical': kick,
              'kickDirection': legacy ? 'right' : turn,
              if (legacy) 'kickTurnArrow': turn,
            }));
        while (rack.supportPositions.isNotEmpty) {
          rack.removeSupport(0);
        }
        rack
          ..addPlannedSupport(6)
          ..addPlannedSupport(55);
        await tester.pumpWidget(MaterialApp(
          home: ExpandedRackView(rack: rack, strutLength: 24),
        ));
        List<Invocation> calls(Finder drawing) {
          final recording = TestRecordingCanvas();
          tester.widget<CustomPaint>(drawing).painter!.paint(
              recording, tester.getSize(drawing));
          return recording.invocations.map((record) => record.invocation).toList();
        }

        List<(Offset, Offset)> lines(Finder drawing, [int color = 0xFFD2DEE7]) {
          return [
            for (final call in calls(drawing))
              if (call.memberName == #drawLine &&
                    (call.positionalArguments[2] as Paint).color.toARGB32() ==
                        color)
                (call.positionalArguments[0] as Offset,
                    call.positionalArguments[1] as Offset),
          ];
        }
        final top = find.descendant(
            of: find.byType(InteractiveViewer), matching: find.byType(CustomPaint));
        final planLines = lines(top);
        final outlets = planLines.where((line) => line.$1.dx == line.$2.dx).toList();
        expect(outlets, hasLength(6));
        for (final (start, end) in outlets) {
          expect(end, outlets.first.$2);
          expect((end.dy - start.dy).sign, turn == 'right' ? -1 : 1);
        }
        // Top shows the incoming strut as a bar and the outlet strut end-on.
        expect(lines(top, 0xFF838E9D), hasLength(1));
        final outletDot = calls(top)
            .where((call) => call.memberName == #drawCircle &&
                (call.positionalArguments[2] as Paint).color.toARGB32() ==
                    0xFFB4C3D1)
            .map((call) => call.positionalArguments.first as Offset)
            .singleWhere((center) => center.dx == outlets.first.$2.dx);
        final topRender = tester.renderObject<RenderBox>(top);
        await tester.tapAt(topRender.localToGlobal(outletDot));
        await tester.pump();
        expect(find.byTooltip('Remove strut'), findsNothing);
        await tester.tap(find.text('Side'));
        await tester.pump();
        final side = find.byKey(const ValueKey('rack-side-run'));
        final conduit = lines(side);
        final slopes = conduit.where((line) => line.$1.dy != line.$2.dy).toList();
        expect(slopes, hasLength(6));
        if (matchBend) {
          final kickStarts = conduit.where((line) => line.$1.dy == line.$2.dy)
              .map((line) => line.$2.dx);
          expect(kickStarts.toSet(), hasLength(1));
        }
        expect(lines(side, 0xFF838E9D), isEmpty);
        final wallMarker = lines(side, Colors.white54.toARGB32());
        expect(wallMarker.length, greaterThan(1));
        final lowestPipe = conduit
            .map((line) => math.max(line.$1.dy, line.$2.dy)).reduce(math.max);
        final sideCallout = calls(side).singleWhere((call) =>
            call.memberName == #drawParagraph);
        expect((sideCallout.positionalArguments[1] as Offset).dy,
            greaterThan(lowestPipe + 20));
        final markerTop = wallMarker.first.$1;
        final markerBottom = wallMarker.last.$2;
        for (final (_, end) in slopes) {
          expect(markerTop.dx, end.dx);
          expect(end.dy, inInclusiveRange(markerTop.dy, markerBottom.dy));
        }
        final sign = kick == 'up' ? -1 : 1;
        for (var i = 0; i < slopes.length; i++) {
          final (start, end) = slopes[i];
          expect(end.dx, closeTo(slopes.first.$2.dx, 1e-8));
          expect((end.dy - start.dy) * sign, greaterThan(0));
          expect((end.dy - start.dy).abs() / (end.dx - start.dx).abs(),
              closeTo(matchBend ? (18 + i * 2) / 24 : math.tan(math.pi / 6), 1e-8));
          if (i > 0) {
            expect((end.dy - slopes[i - 1].$2.dy) * sign, greaterThan(0));
            if (!matchBend) expect(start.dx, greaterThan(slopes[i - 1].$1.dx));
          }
        }
        final (outsideStart, outsideEnd) = slopes.last;
        final render = tester.renderObject<RenderBox>(side);
        await tester.tapAt(render.localToGlobal((outsideStart + outsideEnd) / 2));
        await tester.pump();
        expect(find.textContaining(
            'Kick ${matchBend ? '36.9' : '30'}° · ${kick == 'up' ? 'Rise' : 'Drop'} 18"'),
            findsOneWidget);
        await tester.tap(find.text('Wall'));
        await tester.pump();
        final wall = find.byKey(const ValueKey('rack-wall-elevation'));
        final wallPipes = lines(wall);
        expect(wallPipes, hasLength(6));
        expect(wallPipes.every((line) => line.$1.dy == line.$2.dy), isTrue);
        final topPipe = wallPipes.map((line) => line.$1.dy).reduce(math.min);
        final startLabel = calls(wall).firstWhere((call) =>
            call.memberName == #drawParagraph);
        final origin = startLabel.positionalArguments[1] as Offset;
        expect(origin.dy, lessThan(topPipe - 16));
      });
    }
  }

  testWidgets('Side view keeps the same conduit width into a wall kick',
      (tester) async {
    final rack = RackState()
      ..setPipeProgressionOffsets([0, 4.197, 8.394], sizes: List.filled(3, '2"'))
      ..addStraightSegment(120, multiplier: 3)
      ..setCalcMode(RackCalcMode.kick90)
      ..setKick90Inputs(
        stub: 50, height: 18, angle: 30, leg: 60, matchBendDistance: 24,
        gain: 6.176, takeup: 13.375, clr: 9.25, pipeOD: 2.197,
        method: b.BendingMethod.hook, style: Kick90RackStyle.sameStart,
      );
    addTearDown(rack.dispose);
    rack.addBendSegment('Kick 90', 120, 110,
        stub: 50, leg: 60, direction: 'left', multiplier: 3,
        savedResult: rack.captureResult({'view': 'kick90', 'kickVertical': 'up'}));
    await tester.pumpWidget(MaterialApp(home: ExpandedRackView(
        rack: rack, strutLength: 14, startInSideView: true)));
    final side = find.byKey(const ValueKey('rack-side-run'));
    final recording = TestRecordingCanvas();
    tester.widget<CustomPaint>(side).painter!.paint(recording, tester.getSize(side));
    final widths = [
      for (final record in recording.invocations)
        if (record.invocation case final call when call.memberName == #drawLine &&
            (call.positionalArguments[2] as Paint).color.toARGB32() == 0xFFD2DEE7)
          (call.positionalArguments[2] as Paint).strokeWidth,
    ];
    expect(widths, hasLength(7));
    expect(widths.toSet(), hasLength(1));
  });

  testWidgets('Wall rack carries its stack through two straights and a down 90',
      (tester) async {
    final rack = RackState()
      ..setPipeProgressionOffsets([0, 2, 5], sizes: ['2"', '2"', '2"'])
      ..setCalcMode(RackCalcMode.kick90)
      ..setKick90Inputs(
        stub: 21, height: 18, angle: 30, leg: 60, matchBendDistance: 0,
        gain: 3, takeup: 13, clr: 10, pipeOD: 2.197,
        method: b.BendingMethod.centerline, style: Kick90RackStyle.sameAngle,
      );
    addTearDown(rack.dispose);
    rack
      ..addBendSegment('Kick 90', 120, 81,
          stub: 21, leg: 60, direction: 'right', multiplier: 3,
          savedResult: rack.captureResult({'view': 'kick90', 'kickVertical': 'up'}));
    expect(rack.supportPositions, isEmpty);
    rack
      ..addStraightSegment(48, multiplier: 3)
      ..addStraightSegment(60, multiplier: 3)
      ..addBendSegment('90° Rack', 90, 87,
          stub: 40, leg: 50, direction: 'down', multiplier: 3)
      ..addFittingSegment('Pull Box', 0);
    expect(rack.supportPositions, isNot(contains(36.0)));
    expect(rack.supportPositions, contains(75.0));
    expect(rack.cornerSupportOffset(rack.runSequence.first.id, incoming: false),
        15.0);
    while (rack.supportPositions.isNotEmpty) {
      rack.removeSupport(0);
    }
    rack
      ..addPlannedSupport(103)
      ..addPlannedSupport(161);
    await tester.pumpWidget(MaterialApp(home: ExpandedRackView(
        rack: rack, strutLength: 24, startInSideView: true)));
    List<(Offset, Offset)> conduitLines(String key) {
      final drawing = find.byKey(ValueKey(key));
      final recording = TestRecordingCanvas();
      tester.widget<CustomPaint>(drawing).painter!.paint(
          recording, tester.getSize(drawing));
      return [
        for (final record in recording.invocations)
          if (record.invocation case final call
              when call.memberName == #drawLine &&
                  (call.positionalArguments[2] as Paint).color.toARGB32() == 0xFFD2DEE7)
            (call.positionalArguments[0] as Offset, call.positionalArguments[1] as Offset),
      ];
    }

    final lines = conduitLines('rack-side-run');
    expect(lines, hasLength(6));
    final slopes = lines.where((line) => line.$1.dy != line.$2.dy).toList();
    expect(slopes, hasLength(3));
    expect(slopes.map((line) => line.$2.dx).toSet(), hasLength(1));
    final side = find.byKey(const ValueKey('rack-side-run'));
    final sideRecording = TestRecordingCanvas();
    tester.widget<CustomPaint>(side).painter!.paint(sideRecording, tester.getSize(side));
    final callout = sideRecording.invocations.singleWhere((record) =>
        record.invocation.memberName == #drawParagraph);
    final calloutOrigin = callout.invocation.positionalArguments[1] as Offset;
    final lowestOutlet = slopes.map((line) => line.$2.dy).reduce(math.max);
    expect(calloutOrigin.dy, greaterThan(lowestOutlet + 30));
    expect(calloutOrigin.dy + 36, lessThan(tester.getSize(side).height));
    final sideRender = tester.renderObject<RenderBox>(side);
    await tester.tapAt(sideRender.localToGlobal(calloutOrigin + const Offset(24, 12)));
    await tester.pump();
    final wall = find.byKey(const ValueKey('rack-wall-elevation'));
    expect(find.text('Wall view'), findsOneWidget);
    final viewer = find.ancestor(of: wall, matching: find.byType(InteractiveViewer));
    expect(tester.widget<InteractiveViewer>(viewer).panAxis, PanAxis.aligned);
    final elevation = conduitLines('rack-wall-elevation');
    final wallDrops = elevation.where((line) => line.$1.dx == line.$2.dx).toList();
    final wallRun = elevation.where((line) => line.$1.dy == line.$2.dy).toList();
    expect(elevation, hasLength(15));
    expect(wallRun, hasLength(12));
    expect(wallDrops, hasLength(3));
    expect(wallDrops.map((line) => line.$2.dy).toSet(), hasLength(1));
    for (var pipe = 0; pipe < wallDrops.length; pipe++) {
      final (start, end) = wallDrops[pipe];
      final (inStart, inEnd) = wallRun[9 + pipe];
      expect(end.dy, greaterThan(start.dy));
      expect(inEnd.dx, lessThan(start.dx));
      expect(inEnd.dy, lessThan(start.dy));
      expect(wallRun.take(9).any((line) => line.$2 == inStart), isTrue);
    }
    final recording = TestRecordingCanvas();
    tester.widget<CustomPaint>(wall).painter!.paint(recording, tester.getSize(wall));
    final calls = recording.invocations.map((r) => r.invocation).toList();
    expect(calls.where((call) => call.memberName == #drawParagraph), hasLength(1));
    expect(calls.where((call) => call.memberName == #drawPath), hasLength(3));
    final box = calls.singleWhere((call) => call.memberName == #drawRect && (call.positionalArguments[1] as Paint).style == PaintingStyle.stroke)
        .positionalArguments.first as Rect;
    expect(box.top, wallDrops.first.$2.dy);
    expect(calls.where((call) => call.memberName == #drawRRect &&
        (call.positionalArguments[1] as Paint).color.toARGB32() == 0xFFE6BB81),
        hasLength(9));
    final handles = calls.where((call) => call.memberName == #drawCircle &&
        (call.positionalArguments[2] as Paint).color.toARGB32() == 0xFFB4C3D1)
        .map((call) => call.positionalArguments.first as Offset).toList();
    expect(handles, hasLength(2));
    final render = tester.renderObject<RenderBox>(wall);
    final (kickStart, kickEnd) = wallRun.first;
    await tester.tapAt(render.localToGlobal((kickStart + kickEnd) / 2));
    await tester.pump();
    expect(find.textContaining('Kick 90'), findsOneWidget);
    final kickDimensions = TestRecordingCanvas();
    tester.widget<CustomPaint>(wall).painter!.paint(kickDimensions, tester.getSize(wall));
    final labelOrigins = kickDimensions.invocations
        .where((record) => record.invocation.memberName == #drawParagraph)
        .map((record) => record.invocation.positionalArguments[1] as Offset)
        .toList();
    expect(labelOrigins, hasLength(2));
    expect(labelOrigins.first.dy,
        lessThan(wallRun.take(3).map((line) => line.$1.dy).reduce(math.min)));
    expect(labelOrigins.last.dy,
        greaterThan(wallRun.take(3).map((line) => line.$1.dy).reduce(math.max)));
    final (sectionStart, sectionEnd) = wallRun[6];
    await tester.tapAt(render.localToGlobal(Offset.lerp(sectionStart, sectionEnd, .45)!));
    await tester.pump();
    expect(find.textContaining('Straight Pipes · 60"'), findsOneWidget);
    final straightSelection = TestRecordingCanvas();
    tester.widget<CustomPaint>(wall).painter!.paint(straightSelection, tester.getSize(wall));
    expect(straightSelection.invocations.where((record) {
      final call = record.invocation;
      if (call.memberName != #drawLine) return false;
      final ink = call.positionalArguments[2] as Paint;
      return ink.color.toARGB32() == 0xFF6BE5A7 && ink.strokeCap == StrokeCap.round;
    }), hasLength(3));
    for (final (pipe, stub, leg) in [(0, 40, 50), (2, 45, 55)]) {
      final (from, to) = wallDrops[pipe];
      await tester.tapAt(render.localToGlobal((from + to) / 2));
      await tester.pump();
      expect(find.textContaining('Pipe ${pipe + 1} · Stub $stub" · Leg $leg"'),
          findsOneWidget);
      final dimensions = TestRecordingCanvas();
      tester.widget<CustomPaint>(wall).painter!.paint(dimensions, tester.getSize(wall));
      final ticks = dimensions.invocations.where((record) {
        final call = record.invocation;
        if (call.memberName != #drawLine) return false;
        final ink = call.positionalArguments[2] as Paint;
        return ink.color.toARGB32() == 0xFF6BE5A7 &&
            (ink.strokeWidth - 1.2).abs() < 1e-5;
      });
      expect(ticks, hasLength(6));
      final dropX = wallDrops.map((line) => line.$1.dx);
      final stubY = wallRun.skip(9).map((line) => line.$1.dy);
      final lines = ticks.map((record) => record.invocation.positionalArguments)
          .map((args) => (args[0] as Offset, args[1] as Offset))
          .where((line) => (line.$1 - line.$2).distance > 10.1);
      final stubDimension = lines.singleWhere((line) => line.$1.dy == line.$2.dy).$1.dy;
      final drop = lines.singleWhere((line) => line.$1.dx == line.$2.dx).$1.dx;
      expect(stubDimension < stubY.reduce(math.min) ||
          stubDimension > stubY.reduce(math.max), isTrue);
      expect(drop < dropX.reduce(math.min) || drop > dropX.reduce(math.max), isTrue);
    }
    await tester.tapAt(render.localToGlobal(handles.first));
    await tester.pump();
    expect(find.byTooltip('Remove strut'), findsNothing);
    expect(find.byTooltip('Place another strut'), findsNothing);
    for (final handle in handles.reversed) {
      final gesture = await tester.startGesture(render.localToGlobal(handle));
      await gesture.moveTo(render.localToGlobal(handle + const Offset(25, 0)));
      await tester.pump();
      expect(find.byTooltip('Remove strut'), findsNothing);
      expect(find.byTooltip('Place another strut'), findsNothing);
      await gesture.up();
      await tester.pump();
      expect(find.byTooltip('Remove strut'), findsNothing);
      expect(find.byTooltip('Place another strut'), findsNothing);
      final gap = RackState.inchFmt(
          rack.supportPositions.last - rack.supportPositions.first);
      expect(find.textContaining(handle == handles.last
          ? '$gap from previous strut' : '$gap to next strut'), findsOneWidget);
    }
    expect(rack.supportPositions.first, greaterThan(103));
    expect(rack.supportPositions.last, greaterThan(161));
    await tester.tapAt(render.localToGlobal(box.center));
    await tester.pump();
    expect(find.textContaining('Pull Box ·'), findsOneWidget);
    await tester.tap(find.text('Top'));
    await tester.pump();
    expect(find.byKey(const ValueKey('rack-wall-elevation')), findsNothing);
  });

  testWidgets('A left kick puts the wall drop on the left and reverses strut dragging',
      (tester) async {
    final rack = RackState()
      ..setPipeProgressionOffsets([0, 2, 5], sizes: ['2"', '2"', '2"'])
      ..setCalcMode(RackCalcMode.kick90)
      ..setKick90Inputs(
        stub: 21, height: 18, angle: 30, leg: 60, matchBendDistance: 0,
        gain: 3, takeup: 13, clr: 10, pipeOD: 2.197,
        method: b.BendingMethod.centerline, style: Kick90RackStyle.sameAngle,
      );
    addTearDown(rack.dispose);
    rack
      ..addBendSegment('Kick 90', 120, 81,
          stub: 21, leg: 60, direction: 'left', multiplier: 3,
          savedResult: rack.captureResult({'view': 'kick90', 'kickVertical': 'up'}))
      ..addStraightSegment(60, multiplier: 3)
      ..addBendSegment('90° Rack', 90, 87,
          stub: 40, leg: 50, direction: 'down', multiplier: 3);
    while (rack.supportPositions.isNotEmpty) {
      rack.removeSupport(0);
    }
    rack.addPlannedSupport(103);
    await tester.pumpWidget(MaterialApp(home: ExpandedRackView(
        rack: rack, strutLength: 24)));
    await tester.tap(find.text('Wall'));
    await tester.pump();
    final wall = find.byKey(const ValueKey('rack-wall-elevation'));
    final recording = TestRecordingCanvas();
    tester.widget<CustomPaint>(wall).painter!.paint(recording, tester.getSize(wall));
    final pipes = recording.invocations.map((record) => record.invocation).where(
        (call) => call.memberName == #drawLine &&
            (call.positionalArguments[2] as Paint).color.toARGB32() == 0xFFD2DEE7);
    final firstPoint = pipes.first.positionalArguments.first as Offset;
    final drop = pipes.last.positionalArguments.first as Offset;
    expect(firstPoint.dx, greaterThan(drop.dx));
    final handle = recording.invocations.map((record) => record.invocation).singleWhere(
        (call) => call.memberName == #drawCircle &&
            (call.positionalArguments[2] as Paint).color.toARGB32() == 0xFFB4C3D1);
    final dot = handle.positionalArguments.first as Offset;
    final render = tester.renderObject<RenderBox>(wall);
    final drag = await tester.startGesture(render.localToGlobal(dot));
    await drag.moveTo(render.localToGlobal(dot - const Offset(25, 0)));
    await tester.pump();
    await drag.up();
    await tester.pump();
    expect(rack.supportPositions.single, greaterThan(103));
  });

  testWidgets('Expanded Top collapses tips and pans along either axis in Fit All and Detail',
      (tester) async {
    tester.view.physicalSize = const Size(430, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rack = RackState()..addStraightSegment(120);
    addTearDown(rack.dispose);
    final supports = List<double>.of(rack.supportPositions);
    await tester.pumpWidget(MaterialApp(
      home: ExpandedRackView(rack: rack, strutLength: 12),
    ));
    final viewer = find.byType(InteractiveViewer);
    final canvas = find.descendant(of: viewer, matching: find.byType(CustomPaint));
    final controller = tester.widget<InteractiveViewer>(viewer).transformationController!;
    expect(tester.widget<InteractiveViewer>(viewer).panAxis, PanAxis.aligned);
    for (final label in ['Top', 'Side', 'Detail', 'Fit All', 'Undo', 'Rotate', 'Close']) {
      expect(find.widgetWithText(OutlinedButton, label), findsOneWidget);
    }
    expect(find.textContaining('Pinch to zoom'), findsOneWidget);
    final expandedHeight = tester.getSize(canvas).height;
    await tester.tap(find.byKey(const ValueKey('rack-tips-toggle')));
    await tester.pump();
    expect(find.byKey(const ValueKey('rack-info-bar')), findsNothing);
    expect(find.text('Show tips'), findsOneWidget);
    expect(tester.getSize(canvas).height, greaterThan(expandedHeight));
    final tipsButton = tester.getSize(find.byKey(const ValueKey('rack-tips-toggle')));
    expect(tipsButton.height, lessThanOrEqualTo(48));
    final size = tester.getSize(canvas);
    controller.value = Matrix4.identity()
      ..setTranslationRaw(size.width * .5, size.height * .5, 0);
    expect(controller.value.getTranslation().x, closeTo(size.width * .5, .01));
    expect(controller.value.getTranslation().y, closeTo(size.height * .5, .01));
    await tester.tap(find.text('Fit All'));
    await tester.pump();
    expect(controller.value.getTranslation().x, 0);
    expect(controller.value.getTranslation().y, 0);
    for (final detail in [false, true]) {
      if (detail) {
        await tester.tap(find.text('Detail'));
        await tester.pump();
        expect(controller.value.getMaxScaleOnAxis(), greaterThan(1));
      }
      final before = controller.value.getTranslation();
      await tester.drag(viewer, const Offset(-60, 0));
      await tester.pumpAndSettle();
      await tester.drag(viewer, const Offset(0, 40));
      await tester.pumpAndSettle();
      final after = controller.value.getTranslation();
      expect((after.x - before.x).abs(), greaterThan(15));
      expect((after.y - before.y).abs(), greaterThan(15));
    }
    await tester.tap(find.text('Fit All'));
    await tester.pump();
    expect(controller.value.getMaxScaleOnAxis(), 1);
    expect(controller.value.getTranslation().x, 0);
    expect(controller.value.getTranslation().y, 0);
    await tester.tap(find.byKey(const ValueKey('rack-tips-toggle')));
    await tester.pump();
    expect(find.byKey(const ValueKey('rack-info-bar')), findsOneWidget);
    expect(find.text('Hide tips'), findsOneWidget);
    expect(rack.supportPositions, supports);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A long rack opens tightly fitted and Detail can still zoom',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rack = RackState()
      ..addBendSegment('Right 90', 90, 90, stub: 48, leg: 48, direction: 'right')
      ..addStraightSegment(480);
    addTearDown(rack.dispose);
    await tester.pumpWidget(MaterialApp(
      home: ExpandedRackView(rack: rack, strutLength: 12),
    ));
    await tester.pump();
    final viewer = find.byType(InteractiveViewer);
    final controller = tester
        .widget<InteractiveViewer>(viewer)
        .transformationController!;
    final canvas = find.descendant(of: viewer, matching: find.byType(CustomPaint));
    double visiblePipeSpan() {
      final size = tester.getSize(canvas);
      final painting = TestRecordingCanvas();
      tester.widget<CustomPaint>(canvas).painter!.paint(painting, size);
      final points = [
        for (final record in painting.invocations)
          if (record.invocation case final call
              when call.memberName == #drawLine &&
                  (call.positionalArguments[2] as Paint).color.toARGB32() ==
                      0xFFD2DEE7)
            ...call.positionalArguments.take(2).cast<Offset>(),
      ];
      expect(points, isNotEmpty);
      expect(points.every((p) => (Offset.zero & size).contains(p)), isTrue);
      final x = points.map((p) => p.dx);
      return x.reduce(math.max) - x.reduce(math.min);
    }

    expect(controller.value.getMaxScaleOnAxis(), 1);
    final tightSpan = visiblePipeSpan();
    await tester.tap(find.text('Fit All'));
    await tester.pump();
    expect(visiblePipeSpan(), lessThan(tightSpan));
    await tester.tap(find.text('Detail'));
    await tester.pump();
    expect(controller.value.getMaxScaleOnAxis(), greaterThan(1));
    final beforePan = controller.value.getTranslation().y;
    final centeredX = controller.value.getTranslation().x;
    await tester.drag(find.byType(InteractiveViewer), const Offset(-90, 0));
    await tester.pumpAndSettle();
    expect(controller.value.getTranslation().y, greaterThan(beforePan));
    expect(controller.value.getTranslation().x, centeredX);
    final afterVerticalPan = controller.value.getTranslation().y;
    await tester.drag(find.byType(InteractiveViewer), const Offset(0, 120));
    await tester.pumpAndSettle();
    expect(controller.value.getTranslation().x, greaterThan(centeredX));
    expect(controller.value.getTranslation().y, afterVerticalPan);
    for (var i = 0; i < 40; i++) {
      await tester.drag(find.byType(InteractiveViewer), const Offset(-140, 0));
      await tester.pumpAndSettle();
    }
    final end = controller.value.getTranslation().y;
    await tester.drag(find.byType(InteractiveViewer), const Offset(-140, 0));
    await tester.pumpAndSettle();
    expect(controller.value.getTranslation().y, end);
    final beforeCrossSwipe = controller.value.getTranslation().x;
    await tester.drag(find.byType(InteractiveViewer), const Offset(0, -80));
    await tester.pumpAndSettle();
    expect(controller.value.getTranslation().x, lessThan(beforeCrossSwipe));
    expect(controller.value.getTranslation().y, end);
    await tester.tap(find.text('Fit All'));
    await tester.pump();
    expect(controller.value.getMaxScaleOnAxis(), 1);
    await tester.tap(find.text('Detail'));
    await tester.pump();
    expect(controller.value.getMaxScaleOnAxis(), greaterThan(1));
  });

  for (final (direction, rolling, description) in [
    (0, false, 'Rise 6"'),
    (2, false, 'Drop 6"'),
    (1, true, 'Rise 6" · 4" right'),
  ]) {
    testWidgets('Offset side view shows $description and returns to Top',
        (tester) async {
      tester.view.physicalSize = const Size(430, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final rack = RackState()
        ..setCalcMode(rolling ? RackCalcMode.rollingOffset : RackCalcMode.offset)
        ..setOffsetDirection(direction);
      addTearDown(rack.dispose);
      if (rolling) {
        rack.setRollingOffsetInputs(
          distanceToObstruction: 30,
          verticalOffset: 6,
          horizontalOffset: 4,
          overallLengthValue: 72,
          bendAngleValue: 30,
        );
      } else {
        rack.setOffsetInputs(
          distanceToObstruction: 30,
          offsetHeightValue: 6,
          overallLengthValue: 72,
          bendAngleValue: 30,
        );
      }
      rack.addBendSegment(rolling ? 'Rolling Offset' : 'Offset', 60, 72,
          savedResult: rack.captureResult({'view': 'offset'}));
      await tester.pumpWidget(MaterialApp(
        home: ExpandedRackView(rack: rack, strutLength: 12),
      ));
      await tester.tap(find.text('Side'));
      await tester.pump();
      expect(find.textContaining(description), findsOneWidget);
      expect(find.byKey(const ValueKey('rack-side-viewport')), findsOneWidget);
      expect(
        tester.renderObject(find.byKey(const ValueKey('rack-side-run'))),
        paints
          ..line(strokeWidth: 9)
          ..line(strokeWidth: 9)
          ..line(strokeWidth: 1)
          ..line(strokeWidth: 1)
          ..line(strokeWidth: 1)
          ..line(strokeWidth: 1)
          ..line(strokeWidth: 1.25),
      );
      await tester.tap(find.text('Top'));
      await tester.pump();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.textContaining(description), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final direction in [-1, 1]) {
    testWidgets('Horizontal offset $direction uses the saved bend and carries on',
        (tester) async {
      tester.view.physicalSize = const Size(430, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fullStick = direction == 1;
      final layoutDirection = fullStick
          ? b.OffsetLayoutDirection.pastObstruction
          : b.OffsetLayoutDirection.towardObstruction;
      final rack = RackState()
        ..addStraightSegment(40)
        ..setCalcMode(RackCalcMode.offset)
        ..setOffsetDirection(direction)
        ..setOffsetInputs(
          distanceToObstruction: 30,
          offsetHeightValue: 12,
          overallLengthValue: 60,
          bendAngleValue: 30,
          layoutDirection: layoutDirection,
        )
        ..setFullStick(fullStick);
      addTearDown(rack.dispose);
      final stationLength = fullStick ? 120.0 : 60.0;
      rack
        ..addBendSegment('Offset', 60, stationLength,
            savedResult: rack.captureResult({'view': 'offset'}))
        ..addStraightSegment(30);
      await tester.pumpWidget(MaterialApp(
        home: ExpandedRackView(rack: rack, strutLength: 12),
      ));
      final canvas = tester.renderObject<RenderBox>(find.descendant(
        of: find.byType(InteractiveViewer),
        matching: find.byType(CustomPaint),
      ));

      // A 12-inch offset at 30° has 24 inches of developed travel.
      const axialAdvance = 20.7846096908;
      const shrink = 24 - axialAdvance;
      final axialLength = fullStick ? stationLength - shrink : stationLength;
      final lead = fullStick ? 30.0 : 30.0 + shrink - 24;
      final totalAdvance = 40 + axialLength + 30;
      final scale = (canvas.size.width - 32) / (totalAdvance + 24);
      Future<void> tapPlan(double along, double lateral) async {
        await tester.tapAt(canvas.localToGlobal(Offset(
          canvas.size.width / 2 + (totalAdvance / 2 - along) * scale,
          canvas.size.height / 2 + (6 * direction - lateral) * scale,
        )));
        await tester.pump();
      }

      await tapPlan(40 + lead + axialAdvance / 2, 6.0 * direction);
      expect(find.textContaining(
          'Stage 2 · Offset · Finished ${fullStick ? '116 3/4"' : '60"'}'),
          findsOneWidget);
      await tapPlan(40 + axialLength, 12.0 * direction);
      expect(
        find.text('Coupling · ${RackState.inchFmt(40 + stationLength)} from run start'),
        findsOneWidget,
      );
      await tapPlan(40 + axialLength + 20, 12.0 * direction);
      expect(find.textContaining('Stage 3 · Straight Pipe'), findsOneWidget);
      await tapPlan(40 + lead + axialAdvance / 2, 6.0 * direction);
      await tester.tap(find.byTooltip('Rotate rack view'));
      await tester.pump();
      expect(find.textContaining(
          'Stage 2 · Offset · Finished ${fullStick ? '116 3/4"' : '60"'}'),
          findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Expanded rack marks stock joins and stops them at a pull box',
      (tester) async {
    tester.view.physicalSize = const Size(430, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rack = RackState()
      ..setPipeProgressionOffsets([0, 6], sizes: ['1"', '1"'])
      ..addStraightSegment(240, multiplier: 2)
      ..addStraightSegment(60, multiplier: 2)
      ..addFittingSegment('Pull Box', 0)
      ..addStraightSegment(60, multiplier: 2);
    addTearDown(rack.dispose);
    expect(rack.projectMaterialSummary.couplings, 4);

    await tester.pumpWidget(MaterialApp(
      home: ExpandedRackView(rack: rack, strutLength: 12),
    ));
    await tester.tap(find.text('Fit All'));
    await tester.pump();
    final canvas = tester.renderObject<RenderBox>(find.descendant(
      of: find.byType(InteractiveViewer),
      matching: find.byType(CustomPaint),
    ));
    final scale = (canvas.size.width - 64) / 384;
    Future<void> tapAtStation(double station) async {
      await tester.tapAt(canvas.localToGlobal(Offset(
        canvas.size.width / 2 - (station - 180) * scale,
        canvas.size.height / 2 - 3 * scale,
      )));
      await tester.pump();
    }

    await tapAtStation(120);
    expect(find.text('Coupling · 120" from run start'), findsOneWidget);
    await tapAtStation(240);
    expect(find.text('Coupling · 240" from run start'), findsOneWidget);
    await tapAtStation(300);
    expect(find.textContaining('Pull Box ·'), findsOneWidget);
    expect(find.textContaining('Coupling ·'), findsNothing);
  });

  testWidgets('Holding a strut previews and saves only that support',
      (tester) async {
    tester.view.physicalSize = const Size(430, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rack = RackState()..addStraightSegment(120);
    for (var i = rack.supportPositions.length - 1; i >= 0; i--) {
      rack.removeSupport(i);
    }
    rack
      ..addPlannedSupport(30)
      ..addPlannedSupport(90);
    addTearDown(rack.dispose);
    await tester.pumpWidget(MaterialApp(
      home: ExpandedRackView(rack: rack, strutLength: 12),
    ));
    final canvas = tester.renderObject<RenderBox>(find.descendant(
      of: find.byType(InteractiveViewer),
      matching: find.byType(CustomPaint),
    ));
    final scale = (canvas.size.width - 32) / 144;
    Offset at(double station) => canvas.localToGlobal(
        Offset(canvas.size.width / 2 - (station - 60) * scale,
            canvas.size.height / 2 - 6 * scale - 13));

    await tester.tapAt(at(90));
    await tester.pump();
    expect(find.textContaining('60" from previous strut'), findsOneWidget);

    final drag = await tester.startGesture(at(30));
    await tester.pump(const Duration(milliseconds: 550));
    expect(find.text('Moving strut 1'), findsOneWidget);
    await drag.moveTo(at(48.36));
    await tester.pump();
    expect(find.text('Moving strut 1'), findsOneWidget);
    expect(rack.supportPositions, [30, 90]);
    await drag.up();
    await tester.pump();
    expect(rack.supportPositions, [48.25, 90]);
    expect(find.textContaining('48 1/4" from run start'), findsOneWidget);
    expect(find.byTooltip('Remove strut'), findsNothing);
    expect(rack.runSequence.single.length, 120);

    final secondDrag = await tester.startGesture(at(90));
    await tester.pump(const Duration(milliseconds: 550));
    await secondDrag.moveTo(at(105));
    await tester.pump();
    expect(find.text('Moving strut 2'), findsOneWidget);
    await secondDrag.cancel();
    await tester.pump();
    expect(rack.supportPositions, [48.25, 90]);

    final blockedDrag = await tester.startGesture(at(48.25));
    await tester.pump(const Duration(milliseconds: 550));
    await blockedDrag.moveTo(at(105));
    await tester.pump();
    await blockedDrag.up();
    await tester.pump();
    expect(rack.supportPositions, [89.75, 90]);
    expect(find.textContaining('89 3/4" from run start'), findsOneWidget);

    await tester.tapAt(at(56));
    await tester.pump();
    expect(find.byTooltip('Add strut'), findsNothing);
    expect(rack.supportPositions, [89.75, 90]);
    await startStrutPlacement(tester);
    await tester.pump();
    expect(find.byKey(const ValueKey('rack-strut-cancel')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('rack-strut-cancel')));
    await tester.pump();
    await tester.tapAt(at(56));
    await tester.pump();
    expect(rack.supportPositions, [89.75, 90]);
    await startStrutPlacement(tester);
    await tester.pump();
    await tester.tapAt(at(56));
    await tester.pump();
    expect(find.byKey(const ValueKey('rack-strut-cancel')), findsNothing);
    expect(rack.supportPositions, [56, 89.75, 90]);
    await tester.tapAt(at(65));
    await tester.pump();
    expect(rack.supportPositions, [56, 89.75, 90]);
    await tester.tapAt(at(56));
    await tester.pump();
    expect(find.byTooltip('Remove strut'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('rack-strut-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('rack-remove-strut')));
    await tester.pumpAndSettle();
    await tester.tapAt(at(56));
    await tester.pump();
    expect(rack.supportPositions, [89.75, 90]);
    await tester.tap(find.byTooltip('Undo strut edit'));
    await tester.pump();
    expect(rack.supportPositions, [56, 89.75, 90]);
    final bar = tester.renderObject<RenderBox>(find.byKey(const ValueKey('rack-info-bar')));
    final readoutCenter = bar.globalToLocal(tester.getCenter(
        find.byKey(const ValueKey('rack-selection-readout'))));
    expect(readoutCenter.dx, closeTo(bar.size.width / 2, .01));
    await tester.tap(find.byKey(const ValueKey('rack-strut-menu')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byKey(const ValueKey('rack-remove-strut')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Tap a strut to remove it'), findsOneWidget);
    await tester.tapAt(at(65));
    await tester.pump();
    expect(rack.supportPositions, [56, 89.75, 90]);
    await tester.tap(find.byKey(const ValueKey('rack-strut-cancel')));
    await tester.pump();
    expect(rack.supportPositions, [56, 89.75, 90]);
    await tester.tap(find.byKey(const ValueKey('rack-strut-menu')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byKey(const ValueKey('rack-remove-strut')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tapAt(at(56));
    await tester.pump();
    expect(rack.supportPositions, [89.75, 90]);
    expect(find.byKey(const ValueKey('rack-strut-cancel')), findsNothing);
    await tester.tap(find.byTooltip('Undo strut edit'));
    await tester.pump();
    expect(rack.supportPositions, [56, 89.75, 90]);
  });

  testWidgets('strut drag passes a coupling between straight stages',
      (tester) async {
    tester.view.physicalSize = const Size(430, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rack = RackState()
      ..addStraightSegment(120)
      ..addStraightSegment(120);
    while (rack.supportPositions.isNotEmpty) {
      rack.removeSupport(0);
    }
    rack.addPlannedSupport(120);
    await tester.pumpWidget(MaterialApp(
      home: ExpandedRackView(rack: rack, strutLength: 12),
    ));
    await tester.tap(find.text('Fit All'));
    await tester.pump();
    final canvas = tester.renderObject<RenderBox>(find.descendant(
      of: find.byType(InteractiveViewer),
      matching: find.byType(CustomPaint),
    ));
    final scale = (canvas.size.width - 64) / 264;
    final center = canvas.size.center(Offset.zero);
    await tester.tapAt(canvas.localToGlobal(center));
    await tester.pump();
    expect(find.byTooltip('Remove strut'), findsNothing);
    final drag = await tester.startGesture(canvas.localToGlobal(center));
    await tester.pump(const Duration(milliseconds: 550));
    await drag.moveTo(canvas.localToGlobal(center - Offset(16 * scale, 0)));
    await drag.up();
    await tester.pump();
    expect(rack.supportPositions, [136]);
    await tester.tap(find.byTooltip('Undo strut edit'));
    await tester.pump();
    expect(rack.supportPositions, [120]);
  });

  testWidgets('Rack preview scales conduit and strut together after a size edit',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rack = RackState();
    await tester.pumpWidget(MaterialApp(home: ChangeNotifierProvider.value(
      value: rack,
      child: const RackBuilderScreen(
        startFromBoxTransition: true,
        boxLayoutPipeSizes: ['1"', '1"', '1"'],
        boxLayoutSpacing: 2,
        boxLayoutConduitType: 'EMT',
      ),
    )));
    await tester.pump();

    final first = find.byKey(const ValueKey('rack-preview-pipe-0'));
    final second = find.byKey(const ValueKey('rack-preview-pipe-1'));
    final strut = find.byKey(const ValueKey('rack-preview-strut'));
    expect(find.text('Show tips'), findsOneWidget);
    expect(find.textContaining('Assign a bender'), findsNothing);
    expect(find.text('P1'), findsNothing);
    final firstLabel = find.descendant(of: first, matching: find.text('1"'));
    expect(tester.getCenter(firstLabel), tester.getCenter(first));
    final od = b.emtOD['1.0']!;
    final scale = tester.getSize(first).width / od;
    expect(tester.getSize(strut).width / scale, closeTo(12, 0.001));
    expect((tester.getCenter(second).dx - tester.getCenter(first).dx).abs() /
        scale, closeTo(od + 2, 0.001));

    await tester.tapAt(tester.getCenter(second));
    await tester.pump();
    expect(rack.selectedPipeIndex, 1);
    final sizeChoices = find.byKey(const ValueKey('rack-pipe-size-options'));
    expect(sizeChoices, findsNothing);
    await tester.tap(find.byKey(const ValueKey('rack-back')));
    await tester.pump();
    final size = find.descendant(of: sizeChoices, matching: find.text('2"'));
    await tester.ensureVisible(size);
    await tester.tap(size);
    await tester.pump();
    expect(tester.getSize(second).width / tester.getSize(first).width,
        closeTo(b.emtOD['2.0']! / od, 0.001));
    expect(find.descendant(of: second, matching: find.text('2"')),
        findsOneWidget);
  });

  for (final (height, fullStick) in [
    (60, false), (245, true), (245, false), (220, true), (225, false),
    (255, false),
  ]) {
  final tall = height > 120;
  final twoInch = height == 225 || height == 255;
  testWidgets('90 Up from Box shows its supports in results and the Hub '
      '(rise: $height, full stick: $fullStick)',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rack = RackState();
    if (height == 245) {
      rack.setFloorReference(293, fromBox: false, strutToTop: true);
    }
    await tester.pumpWidget(MaterialApp(home: ChangeNotifierProvider.value(
      value: rack,
      child: RackBuilderScreen(
        startFromBoxTransition: true,
        boxLayoutPipeSizes: twoInch
            ? List.filled(6, '2"') : const ['1"', '1"'],
        boxLayoutSpacing: 2,
        boxLayoutConduitType: 'EMT',
      ),
    )));
    await tester.pump();

    Future<void> tapText(String label) async {
      final target = find.text(label).last;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }

    await tapText('Select Bender Brand (${twoInch ? 2 : 1}")');
    if (!twoInch) await tapText('Ideal');
    await tapText(height == 255 ? b.greenlee555ClassicBrand : twoInch ? 'Greenlee 1818' : '74-033');
    if (!twoInch) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tapText('Continue');
    await tapText('90 Up from Box');
    final dynamic state = tester.state(find.byType(RackBuilderScreen));
    state.wallToSupportCtl.text = twoInch ? '48' : '55 5/8';
    state.distanceFromBoxCtl.text = '$height';
    state.firstSupportFromBoxCtl.text = tall ? '' : '24';
    state.firstSupportPosCtl.text = tall ? '36' : '24';
    state.wallToSupportCtl.text = twoInch ? '48' : '55 5/8';
    rack.select(1);
    if (height == 60) {
      rack.setFloorReference(132, fromBox: false, strutToTop: true);
      rack.setFloorReference(72, fromBox: true);
      state.distanceFromBoxCtl.clear();
    } else if (height == 245) {
      rack.setFloorReference(48, fromBox: true);
      state.distanceFromBoxCtl.clear();
    }
    await tester.pump();
    expect(find.text(tall
        ? 'First Vertical Support (from Box)'
        : 'Vertical Support (from Box)'), findsOneWidget);
    if (fullStick) await tapText('Y');
    if (height == 245 && fullStick) {
      expect(find.textContaining('Full risers leave only 6 3/16"'), findsOneWidget);
      expect(find.textContaining('Cut Pipe 2 to 106 3/16"'), findsOneWidget);
      expect(find.textContaining('stub on Pipe 3'), findsOneWidget);
      expect(rack.runSequence, isEmpty);
    }
    await tapText(height == 245 && fullStick ? 'USE CUT & CONTINUE' : 'CONTINUE');

    expect(rack.selectedPipeIndex, 0);
    if (height == 60) {
      final picture = find.byKey(const ValueKey('rack-starting-point-picture'));
      final next = find.byKey(const ValueKey('rack-result-next-bend'));
      expect(tester.getTopLeft(next).dy - tester.getBottomLeft(picture).dy, closeTo(8, .01));
      final tips = find.byKey(const ValueKey('rack-box-start-tips'));
      expect(tester.getSize(tips).width, closeTo(426, .01));
      final saved = rack.runSequence.single.savedResult;
      await tapText('Show Measurements');
      expect(find.byKey(const ValueKey('rack-starting-point-measurements')), findsOneWidget);
      expect(find.text('Box top to top of strut'), findsOneWidget);
      expect(find.text('60"'), findsOneWidget);
      expect(find.text('Box Top to Strut'), findsNothing);
      expect(find.text('Calculate & Finish'), findsNothing);
      await tapText('Hide Measurements');
      expect(rack.runSequence.single.savedResult, same(saved));
    }
    if (twoInch) {
      final stage = rack.runSequence.single;
      // Classic: 46-3/8 bent stub minus the verified 15-3/8 deduct.
      final markA = height == 255 ? '31"' : '31 3/8"';
      expect(stage.distanceAfter90, 46.375);
      expect(stage.riserCuts.first, 120);
      for (final pipe in stage.savedResult!.pipes) {
        expect(pipe.markC, closeTo(120, 1e-8));
        expect(RackState.inchFmt(pipe.markA), markA);
      }
      expect(rack.supportPositions.take(2), [36, 156]);
      expect(find.textContaining('Off wall 46 3/8" (includes 1 5/8" strut)'),
          findsOneWidget);
      expect(find.text('Next support 120" from last support'), findsOneWidget);
      expect(find.text('Pipe 1 · 120" full stick'), findsOneWidget);
      expect(find.text('Mark C = 120"'), findsOneWidget);
      expect(find.text('Mark A = $markA (stub mark)'), findsOneWidget);
      expect(find.text('Same Mark A and Mark C for all conduits.'), findsOneWidget);
      for (final index in [1, 5, 0]) {
        final pipe = find.byKey(ValueKey('rack-preview-pipe-$index'));
        await tester.ensureVisible(pipe);
        await tester.tapAt(tester.getCenter(pipe));
        await tester.pump();
        expect(rack.selectedPipeIndex, index);
        expect(rack.current.ol, closeTo(120, 1e-8));
        expect(RackState.inchFmt(rack.current.markA), markA);
        expect(find.text('Mark C = 120"'), findsOneWidget);
        expect(find.text('Mark A = $markA (stub mark)'), findsOneWidget);
      }
      if (height == 255) {
        await tapText('Expand');
        expect(find.textContaining('Back of 90 257 1/4"'), findsOneWidget);
      }
      await tester.pump(const Duration(seconds: 4));
      return;
    }
    if (tall) {
      final stage = rack.runSequence.single;
      final pieces = height == 220 ? 1 : 2;
      expect(stage.riserCuts, hasLength(pieces));
      expect(stage.riserCuts.every((cut) => cut > 0 && cut <= 120), isTrue);
      expect(stage.distanceBefore90,
          closeTo(height + b.emtOD['1.0']!, .001));
      if (height == 220) {
        expect(stage.riserCuts, [120]);
        expect(stage.distanceAfter90, inInclusiveRange(19, 25));
        rack.addStraightSegment(120);
        rack.addStraightSegment(120);
        final bendEnd = stage.supportLength;
        expect(rack.supportPositions.any((position) =>
            (position - bendEnd).abs() < 1 ||
            (position - bendEnd - 120).abs() < 1), isFalse);
        await tester.pump(const Duration(seconds: 4));
        return;
      }
      expect(stage.distanceAfter90, closeTo(fullStick ? 104.167 : 54, .01));
      expect(stage.savedResult!.pipes.every((pipe) =>
          pipe.markC <= 120 && pipe.markA >= 0), isTrue);
      expect(rack.supportPositions.take(2), [36, 156]);
      // Each pipe gets a full-stick bend and a full-stick riser.
      // Only the manual off-wall plan can share stock for the two cut risers.
      expect(stage.riserCuts.first, 120);
      expect(stage.riserCuts.last, closeTo(fullStick ? 106.163 : 56, .01));
      if (fullStick) expect(stage.stub, closeTo(20, .001));
      expect(stage.savedResult!.pipes.map((pipe) => pipe.markC), [120, 120]);
      final stubMark = find.textContaining('Mark A = ');
      final cutMark = find.text('Mark C = 120"');
      expect(tester.getTopLeft(stubMark).dy, lessThan(tester.getTopLeft(cutMark).dy));
      expect(stage.riserCuts.last * 2 <= 120, !fullStick);
      expect(rack.projectMaterialSummary.sticks, fullStick ? 6 : 5);
      expect(rack.projectMaterialSummary.couplings, 4);
      expect(find.text('Pipe 1 · 120" full stick'), findsOneWidget);
      await tapText('Expand');
      expect(find.byKey(const ValueKey('rack-side-run')), findsOneWidget);
      final canvas = tester.renderObject<RenderBox>(
          find.byKey(const ValueKey('rack-side-run')));
      final rise = stage.distanceBefore90!;
      final drawing = find.byKey(const ValueKey('rack-side-run'));
      final recording = TestRecordingCanvas();
      tester.widget<CustomPaint>(drawing).painter!.paint(recording, canvas.size);
      final riser = recording.invocations.firstWhere((record) =>
          record.invocation.memberName == #drawLine &&
          (record.invocation.positionalArguments[2] as Paint).strokeWidth == 9);
      final riserStart = riser.invocation.positionalArguments[0] as Offset;
      final riserEnd = riser.invocation.positionalArguments[1] as Offset;
      final scale = (riserStart.dy - riserEnd.dy) / rise;
      Offset handleAt(double station) => canvas.localToGlobal(
          riserStart + Offset(26, -station * scale));
      final shortPieceCenter = stage.riserCuts.first + stage.riserCuts.last / 2;
      await tester.tapAt(canvas.localToGlobal(
          canvas.globalToLocal(handleAt(shortPieceCenter)) - const Offset(26, 0)));
      await tester.pump();
      final readout = find.byKey(const ValueKey('rack-selection-readout'));
      expect(tester.widget<Text>(readout).data,
          'Riser piece 2 · ${RackState.inchFmt(stage.riserCuts.last)} cut');
      await tester.tapAt(canvas.localToGlobal(
          canvas.globalToLocal(handleAt(rise - 12)) - const Offset(26, 0)));
      await tester.pump();
      expect(find.textContaining('Starting point · 90 Up from Box'), findsOneWidget);
      final drag = await tester.startGesture(handleAt(36));
      await tester.pump(const Duration(milliseconds: 550));
      await drag.moveTo(handleAt(42));
      await tester.pump();
      expect(find.text('Moving strut 1'), findsOneWidget);
      expect(rack.supportPositions.first, 36);
      await drag.up();
      await tester.pump();
      expect(rack.supportPositions.take(2), [42, 156]);
      expect(find.text('Strut 1 · 42" from box'), findsOneWidget);
      await tester.tapAt(canvas.localToGlobal(
          canvas.globalToLocal(handleAt(90)) - const Offset(3, 0)));
      await tester.pump();
      expect(find.byTooltip('Add strut'), findsNothing);
      expect(rack.supportPositions.take(2), [42, 156]);
      await startStrutPlacement(tester);
      await tester.pump();
      await tester.tapAt(canvas.localToGlobal(
          canvas.globalToLocal(handleAt(90)) - const Offset(3, 0)));
      await tester.pump();
      expect(find.byKey(const ValueKey('rack-strut-cancel')), findsNothing);
      expect(rack.supportPositions.take(3), [42, 90, 156]);
      await tester.tap(find.byTooltip('Undo strut edit'));
      await tester.pump();
      expect(rack.supportPositions.take(2), [42, 156]);
      expect(stage.riserCuts, rack.runSequence.single.riserCuts);
      await tester.tap(find.byTooltip('Close rack view'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      await tapText('Open Hub');
      expect(find.text('Vertical support 42" from box'), findsNWidgets(2));
      return;
    }
    expect(find.textContaining('Box to top of strut 60"\nOff wall 54"'),
        findsOneWidget);
    expect(find.text('Vertical support 24" from box'), findsOneWidget);
    expect(find.text('Horizontal support 24" from wall'), findsOneWidget);
    expect(find.text('Measure from the rack end'), findsNothing);
    expect(find.text('Show tips'), findsOneWidget);
    expect(find.text('Choose the next bend'), findsNothing);
    await tapText('Show tips');
    expect(find.text('Choose the next bend'), findsOneWidget);
    expect(find.text('Return to starting-point measurements'), findsOneWidget);
    expect(find.textContaining('Same Mark A and Mark C for all conduits.'), findsOneWidget);
    expect(find.text(
      'Tap Expand to open the rack view, where you can hold and drag a strut '
      'to move it.',
    ), findsOneWidget);
    await tapText('Hide tips');

    await expectResultActions(tester);
    await tapText('Expand');
    expect(find.text('Expanded Rack View'), findsOneWidget);
    expect(find.byKey(const ValueKey('rack-side-run')), findsOneWidget);
    expect(find.textContaining('Off wall 54" · Strut 24" from box · Strut 24" off wall'),
        findsOneWidget);
    final drawing = find.byKey(const ValueKey('rack-side-run'));
    final render = tester.renderObject<RenderBox>(drawing);
    TestRecordingCanvas paintSide() {
      final recording = TestRecordingCanvas();
      tester.widget<CustomPaint>(drawing).painter!.paint(recording, render.size);
      return recording;
    }
    final initialCalls = paintSide().invocations.map((record) => record.invocation);
    final riser = initialCalls
        .firstWhere((call) => call.memberName == #drawLine &&
            (call.positionalArguments[2] as Paint).strokeWidth == 9);
    final from = riser.positionalArguments[0] as Offset;
    final to = riser.positionalArguments[1] as Offset;
    expect((riser.positionalArguments[2] as Paint).strokeCap, StrokeCap.butt);
    final startBox = initialCalls.singleWhere((call) => call.memberName == #drawRect && (call.positionalArguments[1] as Paint).style == PaintingStyle.stroke)
        .positionalArguments.first as Rect;
    expect(startBox.width, closeTo(36, 1e-9));
    expect(startBox.height, closeTo(54, 1e-9));
    final wallLine = initialCalls.singleWhere((call) => call.memberName == #drawLine &&
        (call.positionalArguments[2] as Paint).color.toARGB32() == 0xFF83B7CF);
    expect((wallLine.positionalArguments[0] as Offset).dx, closeTo(startBox.right, 1e-9));
    expect((wallLine.positionalArguments[0] as Offset).dy, greaterThan(0));
    expect(startBox.top, closeTo(from.dy, 1e-9));
    expect(startBox.bottom, lessThan(render.size.height));
    await tester.tapAt(render.localToGlobal(Offset.lerp(from, to, .7)!));
    await tester.pump();
    expect(find.textContaining('Starting point · 90 Up from Box'), findsOneWidget);
    final pipe = rack.runSequence.single.savedResult!.pipes.first;
    expect(find.textContaining('All 2 pipes · Mark A ${RackState.inchFmt(pipe.markA)}'
        ' · Mark C ${RackState.inchFmt(pipe.markC)}'), findsOneWidget);
    final drawingCalls = paintSide().invocations.map((record) => record.invocation);
    // Two bend readouts plus the new starting-wall reference label.
    expect(drawingCalls.where((call) => call.memberName == #drawParagraph), hasLength(3));
    expect(drawingCalls.where((call) => call.memberName == #drawLine &&
        (call.positionalArguments[2] as Paint).strokeWidth == 1.5), hasLength(6));
    await tapText('Top');
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tap(find.byTooltip('Close rack view'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tapText('Open Hub');
    expect(find.text('Vertical support 24" from box'), findsNWidgets(2));
    expect(find.text('Horizontal support 24" from wall'), findsNWidgets(2));
    final hubTips = find.byKey(const ValueKey('rack-hub-tips'));
    expect(
      find.descendant(of: hubTips, matching: find.text('Show tips')),
      findsOneWidget,
    );
    expect(find.textContaining('Choose + Bend or + Straight'), findsNothing);
    await tester.tap(
      find.descendant(of: hubTips, matching: find.text('Show tips')),
    );
    await tester.pump();
    expect(find.textContaining('Choose + Bend or + Straight'), findsOneWidget);
    await tapText('Expand Rack View');
    expect(find.text('Expanded Rack View'), findsOneWidget);
    expect(find.text('Hold a strut dot to move it'), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tapText('Fit All');
    await tester.tap(find.byTooltip('Close rack view'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Expanded Rack View'), findsNothing);

    rack.addBendSegment('Left 90', 90, 76,
        stub: 48, leg: 36, direction: 'left');
    rack.addStraightSegment(120);
    rack.addStraightSegment(96);
    rack.addBendSegment('Right 90', 90, 76,
        stub: 48, leg: 36, direction: 'right');
    rack.addFittingSegment('Pull Box', 0);
    final stageIds = rack.runSequence.map((stage) => stage.id).toList();
    await tester.pump();
    await tapText('Expand Rack View');
    expect(find.text('Hold a strut dot to move it'), findsOneWidget);
    await tester.tap(find.byTooltip('Rotate rack view'));
    await tester.pump();
    expect(find.text('Hold a strut dot to move it'), findsOneWidget);
    expect(rack.runSequence.map((stage) => stage.id), orderedEquals(stageIds));
    expect(rack.runSequence.last.label, 'Pull Box');
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Close rack view'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    rack.select(1);
    await tapText('+ BEND');
    await tapText('90s');
    expect(rack.selectedPipeIndex, 0);
    final stageCount = rack.runSequence.length;
    state.stubCtl.text = '140';
    await tester.pump();
    await tapText('MAX PIPE');
    expect(find.textContaining('needs more room than a 120-inch stick'),
        findsOneWidget);
    await tapText('Dismiss');
    state.stubCtl.text = '80';
    state.legCtl.setInches(2.5);
    await tester.pump();
    await tapText('CALCULATE & FINISH');
    expect(find.textContaining('Increase Distance After 90'), findsOneWidget);
    expect(rack.runSequence, hasLength(stageCount));
    expect(find.text('CALCULATE & FINISH'), findsOneWidget);
    await tapText('Dismiss');
    state.legCtl.setInches(36.0);
    await tester.pump();
    await tapText('CALCULATE & FINISH');
    final picture = find.byKey(const ValueKey('rack-result-picture'));
    final expand = find.byKey(const ValueKey('rack-result-expand'));
    final next = find.text('Next Bend');
    await expectResultActions(tester);
    await tester.ensureVisible(expand);
    expect(tester.getTopLeft(expand).dy, greaterThan(tester.getBottomLeft(picture).dy));
    expect(tester.getCenter(next).dy, tester.getCenter(expand).dy);
    expect(tester.getCenter(next).dx, lessThan(tester.getCenter(expand).dx));
    await tester.pump(const Duration(seconds: 4));
  });
  }

  testWidgets('Single-conduit box start explains its marks and opens Next Bend',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rack = RackState();
    addTearDown(rack.dispose);
    await tester.pumpWidget(MaterialApp(home: ChangeNotifierProvider.value(
      value: rack,
      child: const RackBuilderScreen(
        startFromBoxTransition: true,
        boxLayoutPipeSizes: ['1"'],
        boxLayoutSpacing: 2,
        boxLayoutConduitType: 'EMT',
      ),
    )));
    await tester.pump();

    Future<void> tapText(String label) async {
      final target = find.text(label).last;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }

    await tapText('Select Bender Brand (1")');
    await tapText('Ideal');
    await tapText('74-033');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 200));
    await tapText('Continue');
    await tapText('90 Up from Box');
    final dynamic state = tester.state(find.byType(RackBuilderScreen));
    state.distanceFromBoxCtl.text = '60';
    state.firstSupportFromBoxCtl.text = '24';
    state.firstSupportPosCtl.text = '24';
    state.wallToSupportCtl.text = '55 5/8';
    await tester.pump();
    await tapText('Finished floor to top of box');
    final keypad = find.byType(NumericInputKeypad);
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.getSize(keypad).width, 430);
    expect(tester.getBottomLeft(find.text('Finished floor to top of box')).dy,
        lessThan(tester.getTopLeft(keypad).dy));
    expect(tester.widget<NumericInputKeypad>(keypad).selectedUnit, 'FT');
    await tapText('IN');
    await tapText('6');
    await tapText('FT');
    await tester.tap(find.byIcon(Icons.backspace_outlined).last);
    await tester.pump();
    final heightPad = tester.widget<NumericInputKeypad>(keypad);
    expect(heightPad.selectedUnit, 'IN');
    await tapText('FT');
    await tapText('2');
    await tapText('IN');
    await tester.tap(find.byIcon(Icons.backspace_outlined).last);
    await tester.pump();
    expect(find.text("0'"), findsOneWidget);
    await tapText('2');
    await tapText('IN');
    await tapText('6');
    await tapText('7');
    await tester.tap(find.byIcon(Icons.backspace_outlined).last);
    await tester.pump();
    expect(find.text('2\' 6"'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.check_circle).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(rack.startingBoxAboveFloor, 30);
    expect(keypad, findsNothing);
    await tapText('CONTINUE');
    expect(rack.runSequence.single.savedResult!.pipes, hasLength(1));
    await tapText('Show tips');
    expect(find.textContaining('Use the shown Mark A and Mark C for this conduit.'),
        findsOneWidget);
    expect(find.textContaining('Same Mark A and Mark C for all conduits.'),
        findsNothing);
    await tapText('Hide tips');
    final nextBend = find.text('Next Bend');
    await tester.ensureVisible(nextBend);
    expect(tester.getCenter(nextBend).dy, tester.getCenter(find.text('Expand')).dy);
    final stage = rack.runSequence.single;
    await tapText('Next Bend');
    expect(find.text('90s'), findsOneWidget);
    expect(rack.runSequence.single.id, stage.id);
    await tapText('ADD');
    expect(find.text('10 ft (120") added to the Hub'), findsOneWidget);
    expect(rack.runSequence.last.type, RunSegmentType.straight);
    expect(rack.runSequence.last.length, 120);
    await tapText('+');
    await tapText('ADD');
    expect(find.text('20 ft (240") added to the Hub'), findsOneWidget);
    expect(rack.runSequence.last.length, 240);
    await tester.pump(const Duration(seconds: 4));
    expect(find.textContaining('added to the Hub'), findsNothing);
  });

  testWidgets('Box start uses the saved strut and box heights for the rise',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rack = RackState()
      ..setFloorReference(156, fromBox: false, strutToTop: true);
    addTearDown(rack.dispose);
    await tester.pumpWidget(MaterialApp(home: ChangeNotifierProvider.value(
      value: rack,
      child: const RackBuilderScreen(
        startFromBoxTransition: true,
        boxLayoutPipeSizes: ['1"'],
        boxLayoutSpacing: 2,
        boxLayoutConduitType: 'EMT',
      ),
    )));
    await tester.pump();

    Future<void> tapText(String label) async {
      final target = find.text(label).last;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }

    final sizeChoices = find.byKey(const ValueKey('rack-pipe-size-options'));
    expect(sizeChoices, findsNothing);
    await tester.tap(find.byKey(const ValueKey('rack-back')));
    await tester.pump();
    expect(sizeChoices, findsOneWidget);
    await tapText('CONTINUE');
    expect(sizeChoices, findsNothing);
    await tapText('Select Bender Brand (1")');
    await tapText('Ideal');
    await tapText('74-033');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 200));
    await tapText('Continue');
    await tapText('90 Up from Box');

    Color? inputBorder(String label) {
      final row = find.ancestor(
          of: find.text(label), matching: find.byType(GestureDetector)).first;
      final input = find.descendant(of: row, matching: find.byWidgetPredicate(
        (widget) => widget is Container &&
            widget.constraints?.maxWidth == 92 &&
            widget.decoration is BoxDecoration,
      ));
      final decoration = tester.widget<Container>(input).decoration! as BoxDecoration;
      return (decoration.border! as Border).top.color;
    }

    Future<void> confirm() async {
      await tester.tap(find.byIcon(Icons.check_circle).last);
      await tester.pump();
      await tester.pump();
    }

    const box = 'Finished floor to top of box';
    const vertical = 'Vertical Support (from Box)';
    const offWall = 'Horizontal (Off Wall)';
    const wallSupport = 'First Support (from Wall)';
    const guideGreen = Color(0xFF4CAF50);
    expect(find.text('Vertical (Box to Rack)'), findsNothing);
    expect(inputBorder(box), guideGreen);
    await tapText(box);
    await tapText('FT');
    await tapText('6');
    await tapText('IN');
    await tapText('7');
    await confirm();
    expect(inputBorder(box), isNot(guideGreen));
    expect(inputBorder(vertical), guideGreen);
    expect(find.text('Box to top of strut'), findsNothing);
    expect(find.text('Rise to back of 90'), findsNothing);
    expect(find.text('36"'), findsWidgets);
    await tapText('BOT');
    expect(find.text('Box to bottom of strut'), findsNothing);
    await tapText(vertical);
    await confirm();
    expect(inputBorder(offWall), guideGreen);
    await tapText('Y');
    expect(inputBorder(wallSupport), guideGreen);
    await tapText('N');
    expect(inputBorder(offWall), guideGreen);
    await tapText(offWall);
    await tapText('3');
    await tapText('0');
    await confirm();
    expect(inputBorder(wallSupport), guideGreen);
    await tapText(wallSupport);
    await tapText('1');
    await tapText('8');
    await confirm();
    expect(inputBorder(wallSupport), isNot(guideGreen));
    final continueBox = find.ancestor(
        of: find.text('CONTINUE'),
        matching: find.byWidgetPredicate((widget) =>
            widget is Container && widget.constraints?.maxHeight == 40 &&
            widget.decoration is BoxDecoration)).first;
    final continueDecoration = tester.widget<Container>(continueBox).decoration! as BoxDecoration;
    expect((continueDecoration.border! as Border).top.color, guideGreen);
    await tapText('CONTINUE');
    final stage = rack.runSequence.single;
    expect(stage.distanceBefore90, closeTo(77 + 1.163, 1e-8));
    expect(stage.savedResult!.settings['boxStrutReference'], 'Bottom of strut');
    expect(stage.savedResult!.settings['strutAboveFloor'], '154.375');
    expect(rack.supportPositions, contains(36.0));
    expect(rack.floorElevation!.bottom, closeTo(156, 1e-8));
    expect(find.textContaining('Lowest pipe bottom'), findsNothing);
    final horizontal = find.text('Horizontal support 18" from wall');
    final strutHeight = find.text('Finished floor to bottom of strut 12\' 10 3/8"');
    expect(horizontal, findsOneWidget);
    expect(strutHeight, findsOneWidget);
    expect(tester.getTopLeft(strutHeight).dy, greaterThan(tester.getTopLeft(horizontal).dy));
    await tapText('Next Bend');
    expect(find.textContaining('Above finished floor'), findsNothing);
    expect(find.textContaining('Lowest pipe bottom'), findsNothing);
    final addStraights = find.ancestor(
        of: find.text('ADD STRAIGHTS'), matching: find.byType(TweenAnimationBuilder<double>));
    Finder bendButton(String label) =>
        find.ancestor(of: find.text(label), matching: find.byType(Container)).first;
    final customStraight = bendButton('Add Custom Straight Length ▾');
    final nineties = bendButton('90s');
    final offsets = bendButton('Offsets');
    final kicks = bendButton('Kick 90s');
    final routing = bendButton('CONTINUE / BRANCH / END PIPES');
    expect(tester.getRect(customStraight).top - tester.getRect(addStraights).bottom,
        closeTo(8, 1e-6));
    expect(tester.getRect(nineties).top - tester.getRect(customStraight).bottom,
        closeTo(8, 1e-6));
    expect(tester.getRect(offsets).top, tester.getRect(nineties).top);
    expect(tester.getRect(kicks).top - tester.getRect(nineties).bottom, closeTo(8, 1e-6));
    expect(tester.getRect(routing).top - tester.getRect(kicks).bottom, closeTo(8, 1e-6));
    await tester.pump(const Duration(seconds: 4));
  });

  for (final screen in const [
    BenderStartingPointScreen(),
    OffsetStartingPointScreen(),
    SaddleBendScreen(),
  ]) {
  testWidgets('${screen.runtimeType} filters benders by the chosen pipe size',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp(home: screen));

    Future<void> tapText(String label) async {
      final target = find.text(label).last;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }

    await tapText('Select Pipe Size');
    await tapText('1"');
    await tapText('Select Bender Brand');
    // Entries below the viewport are built lazily. Check the offered brands,
    // rather than treating an off-screen brand as filtered out.
    final offered = tester.widget<BenderPickerDialog>(find.byType(BenderPickerDialog))
        .allBrands.map((entry) => entry['name']);
    expect(offered, contains(b.greenlee555ClassicBrand));
    expect(offered, isNot(contains('Klein (Angle Setter) 51606')));
  });
  }

  for (final (label, radius) in [
    ('Klein (Aluminum) 56206', 5.0),
    ('Klein (Angle Setter) 51606', 4.625),
  ]) {
    testWidgets('Back-to-Back 90 resolves the catalog model for $label',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const MaterialApp(home: BackToBack90ScreenV2()));

      Future<void> tapText(String label) async {
        final target = find.text(label).last;
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }

      await tapText('Select Pipe Size');
      await tapText('1/2"');
      await tapText('Select Bender Brand');
      if (radius == 5) {
        final vendor = find.byKey(const ValueKey('bender-vendor-Klein'));
        await tester.ensureVisible(vendor);
        await tester.tap(vendor);
        await tester.pump();
        final material = find.byKey(const ValueKey('bender-material-Klein (Aluminum)'));
        await tester.tap(material);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 800));
        await tester.pump(const Duration(milliseconds: 350));
      } else {
        await tapText(label);
      }
      final dynamic state = tester.state(find.byType(BackToBack90ScreenV2));
      expect(state.radiusCtrl.text, radius == 5 ? '5"' : '4 5/8"');
      expect(find.text(radius == 5 ? '56206' : '51606'), findsOneWidget);
    });

    testWidgets('Kick 90 uses the catalog specs for $label', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const MaterialApp(home: Kick90Screen()));
      Future<void> tapText(String label) async {
        final target = find.text(label).last;
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }

      await tapText('Select Pipe Size');
      await tapText('1/2"');
      await tapText('Select Bender Brand');
      if (radius == 5) {
        final vendor = find.byKey(const ValueKey('bender-vendor-Klein'));
        await tester.ensureVisible(vendor);
        await tester.tap(vendor);
        await tester.pump();
        final material = find.byKey(const ValueKey('bender-material-Klein (Aluminum)'));
        await tester.tap(material);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 800));
        await tester.pump(const Duration(milliseconds: 350));
      } else {
        await tapText(label);
      }
      final dynamic state = tester.state(find.byType(Kick90Screen));
      expect(state.radiusCtrl.text, radius == 5 ? '5' : '4 5/8');
      state.stubCtrl.text = '36';
      state.kickCtrl.text = '6';
      state.angleCtrl.text = '30';
      state.legCtrl.text = '60';
      state.calculate();
      await tester.pump();
      final cut = b.calculateKick90CutLength(
        stub: 36, leg: 60, kickHeight: 6, angleDeg: 30,
        gain90: b.calculateGain90(radius, .706),
      );
      expect(state.markCOut, state.fmtInches(cut));
      expect(find.text('Mark C — Cut length'), findsOneWidget);
    });
  }

  for (final method in b.BendingMethod.values) {
    for (final (c2c, upRight, down, planRight) in [
      (true, false, false, false),
      (false, false, false, false),
      (false, false, false, true),
      if (method == b.BendingMethod.hook) ...[
        (false, false, true, false), (false, false, true, true),
      ],
      if (method == b.BendingMethod.notch) (true, false, true, false),
      if (method == b.BendingMethod.hook) ...[
        (true, true, false, false), (true, true, true, false),
      ],
    ]) {
      final description = upRight
          ? 'Same Angle 2 ${down ? "Down" : "Up"} + Right with five RMC pipes'
          : down && c2c ? 'Same Angle 2 Down + Left with three EMT pipes'
          : 'Kick handoff preserves $method marks; c2c=$c2c'
            '${!c2c ? ", plan ${planRight ? "right" : "left"}, down=$down" : ""}';
      testWidgets(description, (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(430, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final checkMachineInstructions = method == b.BendingMethod.hook && c2c && !upRight;
        // The hand-bender fixture uses a rounded gain instead of 5.694.
        final bender = upRight
            ? b.benderDatabase.firstWhere((entry) => entry.brand == b.greenlee555ClassicBrand &&
                entry.conduitSize == '2.0' && entry.conduitType == b.ConduitType.rigid)
            : checkMachineInstructions
            ? const b.Bender(brand: 'Greenlee 555', model: '',
                conduitSize: '1.25', conduitType: b.ConduitType.emt,
                clr: 8.8125, deduct: 14, gain: 5.292)
            : const b.Bender(brand: 'Ideal', model: '74-066',
                conduitSize: '1.25', conduitType: b.ConduitType.emt,
                clr: 9.75, deduct: 11, gain: 5.6875);
        final height = upRight ? 12.0 : 6.0;
        final od = upRight ? 2.375 : 1.510;
        final pipeCount = upRight ? 5 : 3;
        final a = b.calculateKick90MarkA(stub: 36, takeUp: bender.deduct);
        final markB = b.calculateKick90MarkB(stub: 36, kickHeight: height,
          angleDeg: 30, gain90: bender.gain, pipeOD: od,
          clr: bender.clr, deduct: bender.deduct, method: method);
        final cut = b.calculateKick90CutLength(stub: 36, leg: 60,
          kickHeight: height, angleDeg: 30, gain90: bender.gain);
        final source = KickRackHandoff(stub: 36, height: height, angle: 30, leg: 60,
          markA: a, markB: markB, cut: cut, bender: bender, method: method);
        final rack = RackState();
        await tester.pumpWidget(MaterialApp(home: ChangeNotifierProvider.value(
          value: rack, child: RackBuilderScreen(initialKick: source,
            initialPipeCount: pipeCount,
            initialPipeSizes: List.filled(pipeCount, upRight ? '2"' : '1 1/4"'),
            initialSpacing: 2, initialSpacingIsC2C: c2c && !upRight,
            boxLayoutConduitType: upRight ? 'RMC' : 'EMT', initialIsArrowMethod: false))));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('4. KICK MEASUREMENTS'), findsOneWidget);
        expect(rack.calcMode, RackCalcMode.kick90);
        expect(rack.isFromBox, isFalse);
        expect(rack.allConduits.length, pipeCount);
        expect(rack.allConduits.first.benderBrand, bender.brand);
        expect(rack.allConduits.first.benderGain, bender.gain);
        expect(rack.allConduits.first.markA, closeTo(a, 1e-9));
        expect(rack.allConduits.first.markB, closeTo(markB, 1e-9));
        expect(rack.allConduits.first.ol, closeTo(cut, 1e-9));
        expect(rack.pipeProgressionOffsets[1], closeTo(c2c && !upRight ? 2 : 2 + od, 1e-9));
        expect(rack.runSequence, isEmpty);
        final checkChangePlane = method == b.BendingMethod.centerline && c2c;
        final checkSamePlane = (method == b.BendingMethod.notch && c2c) || upRight;
        final across = !c2c;
        final acrossStyle = method == b.BendingMethod.hook ? 'Forward' : 'Parallel';
        final parallelUp = across && method == b.BendingMethod.notch;
        final style = find.text(across ? acrossStyle :
            checkChangePlane ? 'Same Angle' : 'Same Angle 2');
        if (!upRight && (checkChangePlane || checkSamePlane)) {
          final left = find.byKey(const ValueKey('rack-kick-direction-2'));
          await tester.ensureVisible(left);
          await tester.tap(left);
          await tester.pump();
        }
        if (down && c2c) {
          final downArrow = find.byKey(const ValueKey('rack-kick-direction-1'));
          await tester.ensureVisible(downArrow);
          await tester.tap(downArrow);
          await tester.pump();
        }
        await tester.ensureVisible(style);
        await tester.tap(style);
        await tester.pump();
        if (across) {
          final isParallel = acrossStyle == 'Parallel';
          final turnLabel = find.text('TURN DIRECTION');
          await tester.ensureVisible(turnLabel);
          expect(turnLabel, findsOneWidget);
          expect(find.text('PHOTO ORIENTATION'), findsNothing);
          expect(find.text('KICK DIRECTION'), findsOneWidget);
          expect(find.text('Kick Up / Down'), findsNothing);
          expect(find.text('Kick Left / Right'), findsNothing);
          expect(find.textContaining('Compare the preview with your layout'),
              findsOneWidget);
          for (final (kick, turn, asset) in isParallel
              ? [
                  (3, 0, 'parallel_90.png'),
                  (1, 0, 'parallel_90_2.png'),
                  (3, 2, 'kick_90s_parallel_up_left.png'),
                  (1, 2, 'kick_90s_parallel_down_left.png'),
                ]
              : [
                  (3, 0, 'kick_90_forward.png'),
                  (1, 0, 'kick_forward_90_2.png'),
                  (3, 2, 'kick_90s_forward_up_left.png'),
                  (1, 2, 'kick_90s_forward_down_left.png'),
                ]) {
              await tester.tap(find.byKey(ValueKey('rack-kick-direction-$turn')));
              await tester.pump();
              await tester.tap(find.byKey(ValueKey('rack-kick-direction-$kick')));
              await tester.pump();
              expect(find.byWidgetPredicate((widget) => widget is Image &&
                  widget.image is AssetImage &&
                  (widget.image as AssetImage).assetName.endsWith('/$asset')),
                  findsOneWidget);
          }
          await tester.tap(find.byKey(ValueKey(
              'rack-kick-direction-${planRight ? 3 : 1}')));
          await tester.pump();
          await tester.tap(find.byKey(ValueKey(
              'rack-kick-direction-${(isParallel ? parallelUp : !down) ? 2 : 0}')));
          await tester.pump();
        }
        expect(rack.kick90RackStyle, across
            ? (acrossStyle == 'Parallel'
                ? Kick90RackStyle.parallel : Kick90RackStyle.perpendicular)
            : checkChangePlane
                ? Kick90RackStyle.sameAngle : Kick90RackStyle.sameAngleSamePlane);
        expect(rack.kickStubLength, 36);
        expect(rack.kickLegLength, 60);
        if (across) {
          expect(find.text('Box / Panel Entry Height (Optional)'), findsNothing);
        }
        expect(rack.bendingMethod, method);
        await tester.ensureVisible(find.text('Continue').last);
        await tester.tap(find.text('Continue').last);
        await tester.pump();
        expect(
          tester.getTopLeft(find.text('Leg Length')).dy,
          lessThan(tester.getTopLeft(find.text('Stub Height')).dy),
        );
        expect(tester.getTopLeft(find.text('Kick Height')).dy,
            lessThan(tester.getTopLeft(find.text('Leg Length')).dy));
        expect(find.byKey(const ValueKey('rack-kick-measurement-tips')),
            findsOneWidget);
        if (across && acrossStyle == 'Parallel') {
          final state = tester.state(find.byType(RackBuilderScreen)) as dynamic;
          state.kickStubCtl.clear();
          state.kickHeightCtl.clear();
          await tester.pump();
          expect(state.kickStubCtl.text, isEmpty);
        }
        await tester.ensureVisible(find.text('MAX STUB').first);
        await tester.tap(find.text('MAX STUB').first);
        await tester.pump();
        if (across && acrossStyle == 'Parallel') {
          final state = tester.state(find.byType(RackBuilderScreen)) as dynamic;
          expect(state.kickStubCtl.text, isEmpty);
          await tester.tap(find.text('6').hitTestable().last);
          await tester.tap(find.byIcon(Icons.check_circle).hitTestable().last);
          await tester.pump();
          expect(rack.kickHeight, 6);
        }
        final longest = rack.allConduits.map((p) => p.ol)
            .reduce((a, b) => a > b ? a : b);
        // Exercises the actual button and fractional field round trip. The
        // clear-gap cases formerly rounded the stub up beyond a full stick.
        expect(longest, closeTo(120, 1e-9));
        final exactStub = rack.kickStubLength;
        await tester.ensureVisible(find.text('Continue').last);
        await tester.tap(find.text('Continue').last);
        await tester.pump();
        expect(rack.kickStubLength, exactStub);
        expect(rack.allConduits.map((p) => p.ol)
            .reduce((a, b) => a > b ? a : b), closeTo(120, 1e-9));
        if (checkMachineInstructions) {
          final hookAtA = find.textContaining(
              'align Mark A with the front edge of the hook');
          final hookAtB = find.textContaining(
              'align Mark B with the front edge of the hook');
          expect(hookAtA, findsOneWidget);
          expect(hookAtB, findsOneWidget);
          expect(find.textContaining('adjusts Mark B for the center of bend automatically'),
              findsOneWidget);
          final centerline = find.text('USE CENTERLINE');
          await tester.ensureVisible(centerline);
          await tester.tap(centerline);
          await tester.pump();
          expect(hookAtA, findsOneWidget);
          expect(hookAtB, findsNothing);
          expect(find.textContaining('align Mark B with the center-of-bend line'),
              findsOneWidget);
          await tester.tap(find.text('USE HOOK'));
          await tester.pump();
          expect(hookAtB, findsOneWidget);
        }
        rack.select(pipeCount - 1);
        await tester.pump();
        await tester.ensureVisible(find.text('CALCULATE'));
        await tester.tap(find.text('CALCULATE'));
        await tester.pump();
        expect(rack.selectedPipeIndex, 0);
        expect(rack.runSequence.length, 1);
        if (across) {
          final stage = rack.runSequence.single;
          final isParallel = acrossStyle == 'Parallel';
          final outletUp = isParallel ? parallelUp : !down;
          final expectedTurn = outletUp ? 'up' : 'down';
          expect(stage.direction, expectedTurn);
          expect(stage.savedResult!.settings['kickDirection'],
              planRight ? 'right' : 'left');
          expect(stage.savedResult!.settings['kickVerticalTurn'], expectedTurn);
          if (acrossStyle == 'Parallel') {
            final expectedAsset = switch ((planRight, parallelUp)) {
              (true, true) => 'kick_90s_parallel_up_left.png',
              (true, false) => 'parallel_90.png',
              (false, true) => 'kick_90s_parallel_down_left.png',
              (false, false) => 'parallel_90_2.png',
            };
            expect(stage.savedResult!.settings['asset'],
                'assets/images/rack_builder/$expectedAsset');
          } else {
            final expectedAsset = switch ((planRight, outletUp)) {
              (true, true) => 'kick_90s_forward_up_left.png',
              (true, false) => 'kick_90_forward.png',
              (false, true) => 'kick_90s_forward_down_left.png',
              (false, false) => 'kick_forward_90_2.png',
            };
            expect(stage.savedResult!.settings['asset'],
                'assets/images/rack_builder/$expectedAsset');
          }
          final inside = find.byKey(const ValueKey('rack-preview-pipe-0'));
          final outside = find.byKey(ValueKey('rack-preview-pipe-${pipeCount - 1}'));
          expect(tester.getCenter(inside).dx, planRight
              ? greaterThan(tester.getCenter(outside).dx)
              : lessThan(tester.getCenter(outside).dx));
          expect(rack.allConduits.first.markB, lessThan(rack.allConduits.last.markB));
        }
        expect(rack.runSequence.single.savedResult!.inputs['Kick stub'], exactStub);
        expect(rack.runSequence.single.savedResult!.pipes.map((p) => p.markC)
            .reduce((a, b) => a > b ? a : b), closeTo(120, 1e-9));
        expect(rack.allConduits.map((p) => p.ol)
            .reduce((a, b) => a > b ? a : b), closeTo(120, 1e-9));
        expect(rack.kickLegLength, 60);
        if (checkChangePlane || checkMachineInstructions) {
          final stage = rack.runSequence.single;
          if (checkChangePlane) {
            expect(stage.direction, 'left');
            expect(stage.savedResult!.settings['kickDirection'], 'left');
          }
          final plannedOffset = exactStub + 5;
          stage.outSupportOffset = plannedOffset;
          final plannedStation = rack.supportRunLength + 5;
          rack.removeSupportsByLabel('Support (After Turn)');
          rack.addPlannedSupport(plannedStation,
              label: 'Support (After Turn) | ${RackState.inchFmt(plannedOffset)} | from back of 90');
          await tester.tap(find.text('H'));
          await tester.pump();
          final hubStage = find.byKey(ObjectKey(stage.id));
          await tester.tap(find.descendant(
              of: hubStage, matching: find.text('Kick 90')));
          await tester.pump();
          final inRow = find.text('Distance to Back of 90 (IN)');
          final outRow = find.text('Distance from Back of 90 (OUT)');
          expect(
            tester.getTopLeft(checkChangePlane ? inRow : outRow).dy,
            lessThan(tester.getTopLeft(checkChangePlane ? outRow : inRow).dy),
          );
          final inLeg = find.text('IN  60"');
          final inStrut = find.text('Strut 24"');
          expect(inLeg, findsOneWidget);
          expect(find.text('OUT\n${RackState.inchFmt(exactStub)}'), findsOneWidget);
          expect(inStrut, findsOneWidget);
          expect(tester.getCenter(inStrut).dx, lessThan(tester.getCenter(inLeg).dx));
          expect(find.text('Planned strut ${RackState.inchFmt(plannedOffset)}'),
              findsOneWidget);
          final supportIndex = rack.supportPositions.indexOf(plannedStation);
          expect(rack.moveSupport(supportIndex, plannedStation + 2), isTrue);
          await tester.pump();
          expect(find.text('Planned strut ${RackState.inchFmt(plannedOffset + 2)}'),
              findsOneWidget);
          rack.removeSupport(supportIndex);
          await tester.tap(find.text('H'));
          await tester.pump();
        }
        if (checkChangePlane || checkSamePlane) {
          final inside = find.byKey(const ValueKey('rack-preview-pipe-0'));
          final outside = find.byKey(ValueKey('rack-preview-pipe-${pipeCount - 1}'));
          final firstDot = find.byKey(const ValueKey('rack-result-photo-dot-0'));
          final lastDot = find.byKey(const ValueKey('rack-result-photo-dot-2'));
          final insideDot = lastDot;
          final outsideDot = firstDot;
          Color? dotColor(Finder dot) =>
              (tester.widget<Container>(dot).decoration as BoxDecoration).color;
          await tester.ensureVisible(inside);
          final insideOnRightOfStrip = upRight;
          expect(tester.getCenter(inside).dx, insideOnRightOfStrip
              ? greaterThan(tester.getCenter(outside).dx)
              : lessThan(tester.getCenter(outside).dx));
          expect(rack.selectedPipeIndex, 0);
          expect(dotColor(insideDot), const Color(0xFFE53935));
          if (checkSamePlane) {
            expect(rack.runSequence.single.savedResult!.settings['kickVertical'],
                down ? 'down' : 'up');
            final orderedDots = [
              insideDot,
              find.byKey(const ValueKey('rack-result-photo-dot-1')),
              outsideDot,
            ];
            final firstMark = rack.allConduits.first.markA;
            for (var index = 0; index < pipeCount; index++) {
              final pipe = find.byKey(ValueKey('rack-preview-pipe-$index'));
              await tester.tapAt(tester.getCenter(pipe));
              await tester.pump();
              expect(rack.selectedPipeIndex, index);
              final expectedMark = firstMark + rack.pipeProgressionOffsets[index];
              expect(rack.current.markA, closeTo(expectedMark, 1e-9));
              expect(find.text(RackState.inchFmt(expectedMark)), findsWidgets);
              final dot = index % 3;
              expect(dotColor(orderedDots[dot]), const Color(0xFFE53935));
            }
          }
          if (checkChangePlane) {
            expect(tester.getCenter(insideDot).dy, greaterThan(tester.getCenter(outsideDot).dy));
          } else {
            expect(tester.getCenter(insideDot).dx,
                greaterThan(tester.getCenter(outsideDot).dx));
          }
          await tester.tapAt(tester.getCenter(outside));
          await tester.pump();
          expect(rack.selectedPipeIndex, pipeCount - 1);
          final lastPipeDot = upRight
              ? find.byKey(const ValueKey('rack-result-photo-dot-1'))
              : outsideDot;
          expect(dotColor(lastPipeDot), const Color(0xFFE53935));
          if (upRight) {
            expect(rack.current.ol, closeTo(120, 1e-9));
            final middle = find.byKey(const ValueKey('rack-preview-pipe-2'));
            await tester.tapAt(tester.getCenter(middle));
            await tester.pump();
            expect(rack.selectedPipeIndex, 2);
            expect(rack.current.ol, closeTo(102.5, 1e-9));
            expect(dotColor(outsideDot),
                const Color(0xFFE53935));
          }
          await tester.tapAt(tester.getCenter(inside));
          await tester.pump();
          expect(rack.selectedPipeIndex, 0);
          expect(dotColor(insideDot), const Color(0xFFE53935));
          if (upRight) {
            expect(rack.current.ol, closeTo(85, 1e-9));
            expect(rack.runSequence.single.direction, 'right');
          }
        }
        if (method == b.BendingMethod.notch && c2c) {
          await expectResultActions(tester);
          final expand = find.byKey(const ValueKey('rack-result-expand'));
          final arrow = find.byKey(const ValueKey('rack-measuring-end-arrow'));
          final picture = find.byKey(const ValueKey('rack-result-picture'));
          final next = find.text('Next Bend');
          await tester.ensureVisible(expand);
          expect(find.descendant(of: picture, matching: arrow), findsOneWidget);
          expect(tester.getTopLeft(expand).dy, greaterThan(tester.getBottomLeft(picture).dy));
          expect(tester.getCenter(next).dy, tester.getCenter(expand).dy);
          expect(tester.getCenter(next).dx, lessThan(tester.getCenter(expand).dx));
          await tester.tap(expand);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          expect(find.text('Expanded Rack View'), findsOneWidget);
          await tester.tap(find.byTooltip('Close rack view'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          await tester.tap(find.text('Show tips'));
          await tester.pump();
          expect(find.textContaining('the sequence repeats'), findsOneWidget);
          expect(find.textContaining('Tap H to open the Hub'), findsOneWidget);
          await tester.tap(find.text('Hide tips'));
          await tester.pump();
        }
        final stageId = rack.runSequence.single.id;
        // Back from Results and calculate again must replace this same stage.
        await tester.tap(find.byKey(const ValueKey('rack-back')));
        await tester.pump();
        await tester.ensureVisible(find.text('CALCULATE'));
        await tester.tap(find.text('CALCULATE'));
        await tester.pump();
        expect(rack.runSequence.length, 1);
        expect(rack.runSequence.single.id, same(stageId));
        expect(rack.runSequence.single.savedResult!.inputs['Kick stub'], exactStub);
        final next = find.text('Next Bend');
        await tester.ensureVisible(next);
        await tester.tap(next);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.ensureVisible(find.textContaining('LATEST RESULTS'));
        await tester.tap(find.textContaining('LATEST RESULTS'));
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('rack-back')));
        await tester.pump();
        await tester.ensureVisible(find.text('CALCULATE'));
        await tester.tap(find.text('CALCULATE'));
        await tester.pump();
        expect(rack.runSequence.length, 1);
        expect(rack.runSequence.single.id, same(stageId));
        expect(find.textContaining('exceeds 10ft by'), findsNothing);
        if (method == b.BendingMethod.notch && c2c) {
          final originalStage = rack.runSequence.single;
          final originalPipes = List.of(rack.allConduits);
          await tester.tap(find.byKey(const ValueKey('rack-next-bend')));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          final routing = find.text('CONTINUE / BRANCH / END PIPES');
          await tester.ensureVisible(routing);
          expect(tester.getTopLeft(routing).dy,
              greaterThan(tester.getBottomLeft(find.text('Kick 90s')).dy));
          expect(find.text('Optional'), findsOneWidget);
          await tester.tap(find.text('Show tips').last);
          await tester.pump();
          expect(find.textContaining('Choose your next bend or add a straight section.'),
              findsOneWidget);
          expect(find.textContaining('Continue / Branch / End Pipes is optional.'),
              findsOneWidget);
          await tester.tap(find.text('Hide tips').last);
          await tester.pump();
          await tester.ensureVisible(routing);
          await tester.tap(routing);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          await tester.ensureVisible(find.byKey(const ValueKey('continue-pipe-1')).first);
          await tester.tap(find.byKey(const ValueKey('continue-pipe-1')).first);
          await tester.pump();
          await tester.tap(find.byKey(const ValueKey('continue-pipe-1')).first);
          await tester.pump();
          await tester.ensureVisible(find.text('Apply'));
          await tester.tap(find.text('Apply'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(rack.allConduits.length, 2);
          expect(rack.allConduits.first.id, originalPipes[0].id);
          expect(rack.pipeProgressionOffsets, [0, 4]);
          expect(rack.runSequence.single, same(originalStage));
          expect(originalStage.savedResult!.pipes.length, 3);
          await tester.ensureVisible(find.text('ADD'));
          await tester.tap(find.text('ADD'));
          await tester.pump();
          expect(rack.runSequence.length, 2);
          expect(rack.runSequence.last.multiplier, 2);
          await tester.ensureVisible(find.text('CONTINUE / BRANCH / END PIPES'));
          await tester.tap(find.text('CONTINUE / BRANCH / END PIPES'));
          await tester.pump();
          tester.widget<RackSplitEditor>(find.byType(RackSplitEditor)).onCreate('Left Rack', [0]);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(find.text('Main Rack'), findsOneWidget);
          expect(rack.allConduits.length, 1);
          await tester.ensureVisible(find.text('ADD'));
          await tester.tap(find.text('ADD'));
          await tester.pump();
          // The new branch has its own stage; the main rack does not receive it.
          expect(rack.runSequence.length, 2);
          await tester.ensureVisible(find.text('Main Rack'));
          await tester.tap(find.text('Main Rack'));
          await tester.pump();
          expect(rack.runSequence.length, 2);
          await tester.ensureVisible(find.text('Left Rack'));
          await tester.tap(find.text('Left Rack'));
          await tester.pump();
          await tester.ensureVisible(find.text('Main Rack'));
          await tester.tap(find.text('Main Rack'));
          await tester.pump();
          await tester.ensureVisible(find.textContaining('LATEST RESULTS'));
          await tester.tap(find.textContaining('LATEST RESULTS'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(rack.allConduits.length, 1);
          expect(rack.runSequence.first, same(originalStage));
          // Return from saved review, then choose a genuinely new 90.
          await tester.pageBack();
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await tester.pump();
          rack.setStubLength(66);
          rack.setLegLength(45.1875);
          await tester.pump();
          await tester.ensureVisible(find.text('90s'));
          await tester.pump(const Duration(milliseconds: 300));
          await tester.tap(find.text('90s'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(rack.stubLength, 0);
          expect(rack.legLength, 0);
          expect(rack.runSequence.first, same(originalStage));
        }
        if (checkChangePlane) {
          final rise = rack.runSequence.single.savedResult!.inputs['Kick height']!;
          rack.setFloorReference(164.375 - rise, fromBox: false);
          final nextBend = find.text('Next Bend');
          await tester.ensureVisible(nextBend);
          await tester.tap(nextBend);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await tester.ensureVisible(find.text('90s'));
          await tester.pump();
          await tester.tap(find.text('90s'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          expect(find.byKey(const ValueKey('rack-90-left')), findsNothing);
          expect(find.byKey(const ValueKey('rack-90-right')), findsNothing);
          expect(find.byKey(const ValueKey('rack-90-up')), findsOneWidget);
          expect(find.byKey(const ValueKey('rack-90-down')), findsOneWidget);
          expect(rack.parallel90OnWall, isTrue);
          expect(find.byType(SimpleDialog), findsNothing);
          expect(rack.captureResult({}).settings['direction'], 'down');
          expect(find.text('Inside pipe · Back of 90 above floor'), findsNothing);
          final panel = find.text('Box / Panel Entry Height (Optional)');
          expect(panel, findsOneWidget);
          final up = find.byKey(const ValueKey('rack-90-up'));
          await tester.ensureVisible(up);
          await tester.tap(up);
          await tester.pump();
          expect(rack.captureResult({}).settings['direction'], 'up');
          expect(panel, findsOneWidget);
          expect(find.byKey(const ValueKey('rack-panel-skip')), findsOneWidget);
          final down = find.byKey(const ValueKey('rack-90-down'));
          await tester.ensureVisible(down);
          await tester.tap(down);
          await tester.pump();
          expect(rack.captureResult({}).settings['direction'], 'down');
          expect(panel, findsOneWidget);
          final state = tester.state(find.byType(RackBuilderScreen)) as dynamic;
          state.stubCtl.text = '60';
          await tester.pump();
          final drop = find.text('Distance After 90');
          expect(tester.getTopLeft(panel).dy,
              greaterThan(tester.getTopLeft(drop).dy));
          await tester.ensureVisible(panel);
          await tester.tap(panel);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          expect(find.byType(AlertDialog), findsNothing);
          expect(find.byType(NumericInputKeypad), findsOneWidget);
          await tester.tap(find.byTooltip('Cancel panel height edit'));
          await tester.pump();
          expect(find.byType(NumericInputKeypad), findsNothing);
          await tester.tap(drop);
          await tester.pump();
          expect(find.byType(NumericInputKeypad), findsOneWidget);
          await tester.tap(find.widgetWithText(InkWell, '4').last);
          await tester.tap(find.widgetWithText(InkWell, '0').last);
          await tester.tap(find.byIcon(Icons.check_circle).last);
          await tester.pump();
          expect(rack.legLength, 40);
          await tester.ensureVisible(panel);
          await tester.tap(panel);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          await tester.tap(find.text('FT'));
          await tester.tap(find.widgetWithText(InkWell, '6').last);
          await tester.tap(find.text('IN'));
          await tester.pump();
          expect(find.text('40"'), findsOneWidget);
          expect(find.text('MAX PIPE'), findsOneWidget);
          expect(find.text('ALIGN ENDS'), findsNothing);
          await tester.tap(find.byIcon(Icons.check_circle).last);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          expect(rack.legLength, 40);
          expect(find.text(RackState.feetInchFmt(72)), findsOneWidget);
          expect(find.text('Bent Piece Drop'), findsNothing);
          await tester.tap(find.text('MAX PIPE'));
          await tester.pump();
          final maxLeg = rack.legLength;
          final finish = find.text('CALCULATE & FINISH');
          await tester.ensureVisible(finish);
          await tester.tap(finish);
          await tester.pump();
          final preview = find.byKey(const ValueKey('rack-wall-90-finished-preview'));
          final originalStageCount = rack.runSequence.length;
          await tester.ensureVisible(find.text('Show Measurements'));
          await tester.tap(find.text('Show Measurements'));
          await tester.pump();
          expect(find.text('CALCULATE & FINISH'), findsNothing);
          expect(find.text('Hide Measurements'), findsOneWidget);
          final hide = find.byKey(const ValueKey('rack-90-measurement-action'));
          await tester.ensureVisible(hide);
          await tester.tap(hide);
          await tester.pump();
          expect(find.text('Show Measurements'), findsOneWidget);
          expect(rack.runSequence.length, originalStageCount);
          expect(tester.getSize(find.byKey(const ValueKey('rack-result-picture'))).height,
              lessThanOrEqualTo(100));
          expect(find.descendant(of: preview,
              matching: find.text('Wall 90° Down · Inside pipe 1')), findsOneWidget);
          final photoFinder = find.byKey(const ValueKey('rack-wall-90-photo'));
          final photo = tester.widget<Image>(photoFinder);
          expect((photo.image as AssetImage).assetName, endsWith('parallel_90s_left.png'));
          expect(rack.runSequence.last.savedResult!.settings['wall90FeedDirection'], 'left');
          final transform = find.ancestor(of: photoFinder, matching: find.byType(Transform)).first;
          expect(tester.widget<Transform>(transform).transform.entry(0, 0), 1);
          expect(rack.selectedPipeIndex, 0);
          expect(find.descendant(of: preview,
              matching: find.text('Measure from this end')), findsOneWidget);
          Color? dotColor(int slot) {
            final dot = find.descendant(of: preview,
                matching: find.byKey(ValueKey('rack-result-photo-dot-$slot')));
            return (tester.widget<Container>(dot).decoration! as BoxDecoration).color;
          }
          expect(dotColor(2), const Color(0xFFE53935));
          final photoCenter = tester.getCenter(photoFinder).dx;
          final photoRight = photoCenter + tester.getSize(photoFinder).width / 2;
          final insideDot = find.descendant(of: preview,
              matching: find.byKey(const ValueKey('rack-result-photo-dot-2')));
          expect(tester.getTopLeft(insideDot).dx, greaterThan(photoRight));
          final secondPipe = find.byKey(const ValueKey('rack-preview-pipe-1'));
          await tester.ensureVisible(secondPipe);
          await tester.tapAt(tester.getCenter(secondPipe));
          await tester.pump();
          expect(rack.selectedPipeIndex, 1);
          expect(dotColor(1), const Color(0xFFE53935));
          expect(find.textContaining('Above finished floor'), findsNothing);
          final wallBend = rack.runSequence.last;
          final saved = wallBend.savedResult!;
          expect(saved.settings['panelEntryAboveFloor'], '72.0');
          expect(wallBend.leg, 92.375);
          expect(saved.pipes.map((pipe) => pipe.markC).reduce(math.max), closeTo(120, 1e-8));
          expect(saved.panelStraightCuts, hasLength(1));
          expect(saved.panelStraightCuts.single, closeTo(
              rack.parallel90LongestCutLength - 120, 1e-8));
          expect(saved.panelStraightCuts.single, closeTo(92.375 - maxLeg, 1e-8));
          expect(wallBend.stockStickCountAt(0), 2);
          expect(find.text('Straight Pipe After 90'), findsOneWidget);
          expect(rack.supportRunLength - rack.supportPositions.last,
              inInclusiveRange(0, 36));
          final expand = find.byKey(const ValueKey('rack-result-expand'));
          final export = find.byKey(const ValueKey('rack-result-export-box-layout'));
          final next = find.text('Next Bend');
          await tester.ensureVisible(export);
          final tips = find.ancestor(of: find.text('Show tips'), matching: find.byType(CollapsibleTipsBar));
          final marks = find.ancestor(of: find.text('Straight Pipe After 90'), matching: find.byType(Container)).first;
          expect(tester.getRect(tips).left, tester.getRect(marks).left);
          expect(tester.getRect(tips).right, tester.getRect(marks).right);
          expect(tester.getCenter(next).dx, lessThan(tester.getCenter(export).dx));
          expect(tester.getCenter(export).dx, lessThan(tester.getCenter(expand).dx));
          expect(tester.getSize(export), tester.getSize(expand));
          expect(find.text('EXPORT TO BOX LAYOUT (Optional)'), findsNothing);
          await tester.tap(export);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          expect(find.byType(BoxLayoutModeScreen), findsOneWidget);
          expect(tester.widget<BoxLayoutModeScreen>(find.byType(BoxLayoutModeScreen))
              .prePopulatedStrutDepth, rack.supportDepth);
          await tester.tap(find.descendant(
              of: find.byType(BoxLayoutModeScreen),
              matching: find.byIcon(Icons.arrow_back)).first);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          await tester.ensureVisible(expand);
          await tester.tap(expand);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          await tester.tap(find.text('Wall'));
          await tester.pump();
          final elevation = find.byKey(const ValueKey('rack-wall-elevation'));
          final canvas = TestRecordingCanvas();
          tester.widget<CustomPaint>(elevation).painter!.paint(canvas, tester.getSize(elevation));
          final calls = canvas.invocations.map((record) => record.invocation).toList();
          final boxCall = calls.singleWhere((call) => call.memberName == #drawRect &&
              (call.positionalArguments[1] as Paint).style == PaintingStyle.stroke);
          final box = boxCall.positionalArguments[0] as Rect;
          final entries = calls.where((call) {
            if (call.memberName != #drawLine) return false;
            final (from, to, paint) = (call.positionalArguments[0] as Offset,
                call.positionalArguments[1] as Offset, call.positionalArguments[2] as Paint);
            return paint.color.toARGB32() == 0xFFD2DEE7 &&
                paint.strokeCap == StrokeCap.butt && from.dx == to.dx &&
                from.dy < box.top && to.dy == box.top &&
                to.dx > box.left && to.dx < box.right;
          });
          expect(entries, hasLength(3));
          expect(entries.every((entry) => calls.indexOf(entry) < calls.indexOf(boxCall)),
              isTrue);
          bool onPanelDrop(Offset point) =>
              point.dx > box.left && point.dx < box.right && point.dy < box.top;
          final extensionSleeves = calls.where((call) =>
              call.memberName == #translate && onPanelDrop(Offset(
                call.positionalArguments[0] as double,
                call.positionalArguments[1] as double,
              )));
          final mergedCoupling = calls.where((call) {
            if (call.memberName != #drawLine ||
                (call.positionalArguments[2] as Paint).color.toARGB32() != 0xFFE6BB81) {
              return false;
            }
            final a = call.positionalArguments[0] as Offset;
            final b = call.positionalArguments[1] as Offset;
            return a.dy == b.dy && onPanelDrop(a) && onPanelDrop(b);
          });
          expect(extensionSleeves.length + 3 * mergedCoupling.length, 3);
          final render = tester.renderObject<RenderBox>(elevation);
          final entry = entries.first;
          final dropStart = entry.positionalArguments[0] as Offset;
          final dropEnd = entry.positionalArguments[1] as Offset;
          await tester.tapAt(render.localToGlobal(Offset.lerp(dropStart, dropEnd, .86)!));
          await tester.pump();
          expect(find.textContaining('Straight Pipe · ${RackState.inchFmt(saved.panelStraightCuts.single)}'), findsOneWidget);
          final bentDrop = wallBend.leg! - saved.panelStraightCuts.single;
          final beforeTurn = wallBend.stub!;
          final dimensions = TestRecordingCanvas();
          tester.widget<CustomPaint>(elevation).painter!.paint(dimensions, tester.getSize(elevation));
          expect(dimensions.invocations.where((record) {
            final call = record.invocation;
            if (call.memberName != #drawLine) return false;
            final paint = call.positionalArguments[2] as Paint;
            return paint.color.toARGB32() == 0xFF6BE5A7 &&
                (paint.strokeWidth - 1.2).abs() < 1e-5;
          }), hasLength(3));
          final highlighted = dimensions.invocations.map((item) => item.invocation).where((call) =>
              call.memberName == #drawLine &&
              (call.positionalArguments[2] as Paint).color.toARGB32() == 0xFF6BE5A7 &&
              (call.positionalArguments[2] as Paint).strokeWidth > 2).toList();
          expect(highlighted, hasLength(1));
          final highlightStart = highlighted.single.positionalArguments[0] as Offset;
          expect(highlightStart.dy, greaterThan(dropStart.dy));
          await tester.tapAt(render.localToGlobal(Offset.lerp(dropStart, highlightStart, .5)!));
          await tester.pump();
          expect(find.textContaining(
              'Stub ${RackState.inchFmt(math.min(beforeTurn, bentDrop))} · '
              'Leg ${RackState.inchFmt(math.max(beforeTurn, bentDrop))}'), findsOneWidget);
          final couplingY = extensionSleeves.isNotEmpty
              ? extensionSleeves.first.positionalArguments[1] as double
              : (mergedCoupling.first.positionalArguments[0] as Offset).dy;
          expect(dimensions.invocations.any((record) {
            final call = record.invocation;
            if (call.memberName != #drawLine) return false;
            final from = call.positionalArguments[0] as Offset;
            final to = call.positionalArguments[1] as Offset;
            final paint = call.positionalArguments[2] as Paint;
            return paint.color.toARGB32() == 0xFF6BE5A7 && paint.strokeWidth == 1 &&
                (from.dy - couplingY).abs() < .001 && from.dy == to.dy;
          }), isTrue);
          await tester.tapAt(render.localToGlobal(Offset.lerp(dropStart, dropEnd, .12)!));
          await tester.pump();
          expect(find.textContaining(
              'Stub ${RackState.inchFmt(math.min(beforeTurn, bentDrop))} · '
              'Leg ${RackState.inchFmt(math.max(beforeTurn, bentDrop))}'), findsOneWidget);
          final bentDimensions = TestRecordingCanvas();
          tester.widget<CustomPaint>(elevation).painter!.paint(bentDimensions, tester.getSize(elevation));
          final bentTicks = bentDimensions.invocations.map((item) => item.invocation).where((call) =>
              call.memberName == #drawLine &&
              (call.positionalArguments[2] as Paint).color.toARGB32() == 0xFF6BE5A7 &&
              ((call.positionalArguments[2] as Paint).strokeWidth - 1.2).abs() < 1e-5).toList();
          expect(bentTicks, hasLength(6));
          final labelRects = bentDimensions.invocations.map((item) => item.invocation)
              .where((call) => call.memberName == #drawRect &&
                  (call.positionalArguments[1] as Paint).color.toARGB32() == 0xFF101215)
              .map((call) => call.positionalArguments[0] as Rect).toList();
          final dimensionHandles = bentDimensions.invocations.map((item) => item.invocation)
              .where((call) => call.memberName == #drawCircle &&
                  (call.positionalArguments[2] as Paint).color.toARGB32() == 0xFFB4C3D1);
          expect(labelRects.length, greaterThanOrEqualTo(2));
          for (final label in labelRects) {
            for (final handle in dimensionHandles) {
              expect(label.overlaps(Rect.fromCircle(
                  center: handle.positionalArguments[0] as Offset,
                  radius: (handle.positionalArguments[1] as double) + 3)), isFalse);
            }
          }
          final verticalDimension = bentTicks.singleWhere((call) {
            final from = call.positionalArguments[0] as Offset;
            final to = call.positionalArguments[1] as Offset;
            return from.dx == to.dx && (from.dy - to.dy).abs() > 10;
          });
          final dropEdge = entries.map((call) => (call.positionalArguments[0] as Offset).dx)
              .reduce(math.min);
          expect((verticalDimension.positionalArguments[0] as Offset).dx, lessThan(dropEdge));
          final handles = calls.where((call) => call.memberName == #drawCircle &&
              (call.positionalArguments[2] as Paint).color.toARGB32() == 0xFFB4C3D1);
          final firstDropHandle = handles.map((call) => call.positionalArguments[0] as Offset)
              .where((center) => center.dy > dropStart.dy)
              .reduce((a, b) => a.dy < b.dy ? a : b);
          await tester.tapAt(render.localToGlobal(firstDropHandle));
          await tester.pump();
          expect(find.textContaining('along outside pipe from previous strut'), findsOneWidget);
          final span = TestRecordingCanvas();
          tester.widget<CustomPaint>(elevation).painter!.paint(span, tester.getSize(elevation));
          expect(span.invocations.any((record) {
            final call = record.invocation;
            if (call.memberName != #drawPath) return false;
            final paint = call.positionalArguments[1] as Paint;
            final bounds = (call.positionalArguments[0] as Path).getBounds();
            return paint.color.toARGB32() == 0xFF6BE5A7 && paint.strokeWidth == 1.25 &&
                bounds.width > 10 && bounds.height > 10;
          }), isTrue);
          final centers = handles.map((call) => call.positionalArguments[0] as Offset).toList();
          final previousHandle = centers[centers.indexOf(firstDropHandle) - 1];
          await tester.tapAt(render.localToGlobal(previousHandle));
          await tester.pump();
          expect(find.textContaining('along outside pipe to next strut'), findsOneWidget);
          final panelStrut = handles
              .reduce((a, b) => (a.positionalArguments[0] as Offset).dy >
                  (b.positionalArguments[0] as Offset).dy ? a : b);
          final handle = panelStrut.positionalArguments[0] as Offset;
          final wallViewer = find.ancestor(of: elevation, matching: find.byType(InteractiveViewer));
          final zoom = tester.widget<InteractiveViewer>(wallViewer).transformationController!;
          const zoomFactor = 3.0;
          zoom.value = Matrix4.diagonal3Values(zoomFactor, zoomFactor, 1)
            ..setTranslationRaw(-handle.dx * (zoomFactor - 1), -handle.dy * (zoomFactor - 1), 0);
          await tester.pump();
          final zoomed = TestRecordingCanvas();
          tester.widget<CustomPaint>(elevation).painter!.paint(zoomed, tester.getSize(elevation));
          final zoomedStrut = zoomed.invocations.map((record) => record.invocation)
              .where((call) => call.memberName == #drawCircle &&
                  (call.positionalArguments[2] as Paint).color.toARGB32() == 0xFFB4C3D1)
              .reduce((a, b) => (a.positionalArguments[0] as Offset).dy >
                  (b.positionalArguments[0] as Offset).dy ? a : b);
          expect((zoomedStrut.positionalArguments[1] as double) * zoomFactor,
              greaterThan(panelStrut.positionalArguments[1] as double));
          await tester.tapAt(render.localToGlobal(zoomedStrut.positionalArguments[0] as Offset));
          await tester.pump();
          final remove = find.byTooltip('Remove strut');
          final add = find.byTooltip('Place another strut');

          expect(find.textContaining('to box / panel entry'), findsOneWidget);
          expect(remove, findsNothing);
          expect(add, findsNothing);
          expect(find.textContaining('from previous strut'), findsOneWidget);
          zoom.value = Matrix4.identity();
          await tester.pump();
          final supportsBeforePlacement = List<double>.of(rack.supportPositions);
          final placement = render.localToGlobal(Offset.lerp(dropStart, dropEnd, .65)!);
          await tester.tapAt(placement);
          await tester.pump();
          expect(rack.supportPositions, supportsBeforePlacement);
          expect(find.byTooltip('Add strut'), findsNothing);
          await startStrutPlacement(tester);
          await tester.pump();
          await tester.tapAt(placement);
          await tester.pump();
          expect(rack.supportPositions, hasLength(supportsBeforePlacement.length + 1));
          expect(find.byKey(const ValueKey('rack-strut-cancel')), findsNothing);
          await tester.tap(find.byTooltip('Undo strut edit'));
          await tester.pump();
          expect(rack.supportPositions, supportsBeforePlacement);
          await tester.tap(find.byTooltip('Close rack view'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          await tester.tap(find.text('H'));
          await tester.pump();
          final hubBend = find.byKey(ObjectKey(wallBend.id));
          final bendHeader = find.descendant(of: hubBend, matching: find.text(wallBend.label));
          await tester.ensureVisible(bendHeader);
          await tester.tap(bendHeader);
          await tester.pump();
          expect(find.text('Straight cuts after 90 (per pipe)'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 4));
        rack.dispose();
      });
    }
  }
}

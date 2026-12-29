import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/rack_builder_11.dart';
import 'package:pipe_and_wire_clean/keypad_5.dart' show NumericInputKeypad;
import 'package:pipe_and_wire_clean/offset_starting_point_screen.dart' show OffsetStartingPointScreen;
import 'package:pipe_and_wire_clean/bending_data.dart' show OffsetLayoutDirection, BendingMethod, ConduitType, matchingBenderModels;

Widget phoneInsets(BuildContext context, Widget? child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
        padding: const EdgeInsets.only(top: 59, bottom: 34),
        viewPadding: const EdgeInsets.only(top: 59, bottom: 34)),
    child: RepaintBoundary(key: const ValueKey('offset-test-phone'), child: child!));

Future<void> screenshot(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('offset-test-phone')));
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('.dart_tool/$name.png').writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> phone(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.runAsync(() async {
    final file = File('C:/Windows/Fonts/segoeui.ttf');
    if (file.existsSync()) {
      await (FontLoader('Roboto')..addFont(Future.value(
          ByteData.sublistView(await file.readAsBytes())))).load();
    }
  });
}

Future<void> mountOffset(WidgetTester tester, RackState rack,
    {required int count, required int direction, bool rolling = false}) async {
  await tester.pumpWidget(MaterialApp(builder: phoneInsets, home: ChangeNotifierProvider.value(
    value: rack, child: RackBuilderScreen(
      startInOffsetMode: !rolling, startInRollingOffsetMode: rolling,
      initialDirection: direction, initialDistance: 85, initialOffsetHeight: 8,
      initialHorizontalRoll: 6, initialAngle: 30, initialFullStick: true,
      initialPipeCount: count, initialPipeSizes: List.filled(count, '3/4"'),
      initialSpacing: 2, initialSpacingIsC2C: false,
    ))));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

void main() {
  testWidgets('rack selected rigid pipe edits and commits its own allowances', (tester) async {
    await phone(tester);
    final rack = RackState();
    addTearDown(rack.dispose);
    final bender = matchingBenderModels(brand: 'Greenlee 1818', conduitSize: '1.0', conduitType: ConduitType.rigid).single;
    await tester.pumpWidget(MaterialApp(builder: phoneInsets,
      home: ChangeNotifierProvider.value(value: rack, child: RackBuilderScreen(
        startInOffsetMode: true, initialDirection: 1, initialDistance: 66,
        initialOffsetHeight: 6, initialAngle: 30, initialOverallLength: 100,
        initialPipeCount: 2, initialPipeSizes: const ['1"', '1"'], initialSpacing: 2,
        boxLayoutConduitType: 'RMC', initialBender: bender,
        initialBendingMethod: BendingMethod.hook, initialIsArrowMethod: false,
      ))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    final first = rack.allConduits.first.ol;
    final second = rack.allConduits.last.ol;
    rack.select(1);
    await tester.pump();
    final button = find.text('P2 · Rigid cut length adjustments');
    await tester.scrollUntilVisible(button, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(tester.getCenter(find.text('START')).dx,
        greaterThan(tester.getCenter(find.text('END')).dx));
    tester.widget<Slider>(find.byKey(const ValueKey('Start adjustment'))).onChanged!(.75);
    tester.widget<Slider>(find.byKey(const ValueKey('End adjustment'))).onChanged!(-.375);
    await tester.pump();
    await tester.tap(find.text('Apply'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(rack.allConduits.first.ol, first);
    expect(rack.allConduits.last.ol, second + .375);
    expect(rack.runSequence.last.savedResult!.pipes.last.endAllowance, -.375);
    expect(rack.runSequence.last.savedResult!.pipes.last.markC, second + .375);
    expect(find.text('P2 · Rigid allowances applied · Edit'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('rigid offset applies signed allowances once and reuses saved pairs',
      (tester) async {
    await phone(tester);
    await tester.pumpWidget(MaterialApp(
        builder: phoneInsets, home: const OffsetStartingPointScreen()));
    Future<void> tap(Finder finder) async {
      await tester.pump(const Duration(milliseconds: 450));
      await tester.ensureVisible(finder);
      await tester.pump();
      await tester.tap(finder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
    }
    await tap(find.text('RIGID'));
    await tap(find.text('SKIP BENDER INFO'));
    await tap(find.text('Full'));
    await tap(find.text('NO'));
    final dynamic offset = tester.state(find.byType(OffsetStartingPointScreen));
    offset.offsetHeightCtl.text = '8';
    offset.angleCtl.text = '30';
    offset.distanceCtl.text = '66';
    offset.overallCtl.text = '100';
    await tester.pump();
    await tap(find.text('DONE'));
    await tap(find.text('PAST OBSTRUCTION'));
    await tap(find.text('CONTINUE'));
    await tap(find.text('4. CALCULATE'));
    final original = [offset.markA, offset.markB, offset.markC]
        .map((mark) => RackState.parseInches(mark as String)).toList();
    await tap(find.text('Rigid cut length adjustments'));
    expect(find.text('Tape-measure end'), findsOneWidget);
    expect(find.text('Cut end'), findsOneWidget);
    expect(tester.getCenter(find.text('START')).dx,
        greaterThan(tester.getCenter(find.text('END')).dx));
    expect(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)), findsNothing);
    Future<void> adjust(String label, double value) async {
      final slider = tester.widget<Slider>(find.byKey(ValueKey(label)));
      expect(slider.min, -1.5);
      expect(slider.max, 1.5);
      expect(slider.divisions, 48);
      slider.onChanged!(value);
      await tester.pump();
    }
    await adjust('Start adjustment', .5);
    await adjust('End adjustment', -.25);
    await tap(find.text('Save allowances for reuse'));
    await screenshot(tester, 'rigid_offset_allowance_dialog');
    await tap(find.text('Apply'));
    final adjusted = [offset.markA, offset.markB, offset.markC]
        .map((mark) => RackState.parseInches(mark as String)).toList();
    expect(adjusted, [original[0] + .5, original[1] + .5, original[2] + .25]);
    await tester.pump(const Duration(milliseconds: 450));
    await screenshot(tester, 'rigid_offset_adjusted_results');
    offset.calculate();
    await tester.pump(const Duration(milliseconds: 450));
    expect(RackState.parseInches(offset.markC as String), adjusted[2]);
    await tap(find.text('Rigid allowances applied · Edit'));
    await tap(find.text('Clear'));
    expect(RackState.parseInches(offset.markC as String), original[2]);
    await tap(find.text('Rigid cut length adjustments'));
    await adjust('Start adjustment', 0);
    await adjust('End adjustment', .6875);
    await tap(find.byTooltip('Increase End adjustment'));
    await tap(find.text('Apply'));
    expect(RackState.parseInches(offset.markA as String), original[0]);
    expect(RackState.parseInches(offset.markB as String), original[1]);
    expect(RackState.parseInches(offset.markC as String), original[2] + .75);
    await tap(find.text('Rigid allowances applied · Edit'));
    await tap(find.text('Use saved allowances'));
    await tap(find.text('Start +1/2″ / End -1/4″'));
    await tap(find.text('Apply'));
    expect(RackState.parseInches(offset.markC as String), adjusted[2]);
    expect(find.text('Rigid allowances applied · Edit'), findsOneWidget);
    await tap(find.text('Parallel'));
    offset.parallelPipeCountCtl.text = '2';
    offset.parallelSpacingCtl.text = '2';
    await tester.pump();
    await tap(find.text('SHOW RESULTS'));
    expect(find.text('Open Parallel Offset?'), findsOneWidget);
    await tap(find.text('Cancel'));
    expect(RackState.parseInches(offset.markC as String), adjusted[2]);
    await tap(find.text('SHOW RESULTS'));
    await tap(find.text('Open Parallel'));
    final rack = tester.element(find.byType(RackBuilderScreen)).read<RackState>();
    expect(rack.overallLength, 100);
    expect(rack.offsetDistance, 66);
    await tester.pump(const Duration(seconds: 4));
    Navigator.of(tester.element(find.byType(RackBuilderScreen))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(RackState.parseInches(offset.markC as String), adjusted[2]);
  });

  testWidgets('Greenlee 1818 Offset defaults to hook and offers centerline',
      (tester) async {
    await phone(tester);
    SharedPreferences.setMockInitialValues({'last_bending_setup_v1':
      '{"brand":"Greenlee 1818","size":"1.0","type":"rigid"}'});
    await tester.pumpWidget(MaterialApp(builder: phoneInsets, home: const OffsetStartingPointScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pump();
      await tester.tap(finder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
    }
    await tap(find.text('Use Previous'));
    expect(find.textContaining('Greenlee 1818'), findsOneWidget);
    await tap(find.text('DONE'));
    await tap(find.text('Full'));
    await tap(find.text('NO'));
    final dynamic offset = tester.state(find.byType(OffsetStartingPointScreen));
    offset.offsetHeightCtl.text = '6';
    offset.angleCtl.text = '30';
    offset.distanceCtl.text = '66';
    offset.overallCtl.text = '100';
    await tester.pump();
    await tap(find.text('CONTINUE'));
    await tap(find.text('PAST OBSTRUCTION'));
    await tap(find.text('CONTINUE'));
    expect(find.text('ARROW'), findsNothing);
    expect(find.text('HOOK'), findsOneWidget);
    expect(find.text('CENTERLINE'), findsOneWidget);
    expect(find.textContaining('front edge of the hook'), findsWidgets);
    await tap(find.text('CENTERLINE'));
    expect(find.textContaining('center-of-bend mark'), findsWidgets);
  });

  for (final direction in [-1, 1]) {
    testWidgets('standalone Parallel Offset hands off direction $direction',
        (tester) async {
      await phone(tester);
      await tester.pumpWidget(MaterialApp(
          builder: phoneInsets, home: const OffsetStartingPointScreen()));
      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.pump();
        await tester.tap(target);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }

      await tap(find.text('SKIP BENDER INFO'));
      await tap(find.text('Full'));
      await tap(find.text('YES'));
      final dynamic offset = tester.state(find.byType(OffsetStartingPointScreen));
      offset.offsetHeightCtl.text = '8';
      offset.angleCtl.text = '30';
      offset.distanceCtl.text = '66';
      await tester.pump();
      await tap(find.text('DONE'));
      await tap(find.text('PAST OBSTRUCTION'));
      await tap(find.text('CONTINUE'));
      await tap(find.text('4. CALCULATE'));
      expect(find.text('Mark C (Cut)'), findsOneWidget);
      expect(find.text('Distance Between Bends'), findsNothing);
      await tap(find.text('Bend Specs'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Distance Between Bends'), findsOneWidget);
      expect(find.text('16"'), findsWidgets);
      expect(find.text('Shrink'), findsOneWidget);
      await tap(find.textContaining('View Triangle'));
      expect(find.text('Offset Triangle'), findsOneWidget);
      await tap(find.byType(BackButton));
      expect(offset.angleCtl.text, '30');
      await tap(find.textContaining('View Triangle'));
      await tap(find.byKey(const ValueKey('triangle-field-adj')));
      await tap(find.byKey(const ValueKey('triangle-field-opp')));
      await tap(find.text('2'));
      await tap(find.text('0'));
      await tap(find.text('✓'));
      await tap(find.text('Apply to Offset'));
      expect(offset.angleCtl.text, '21.8');
      expect(offset.offsetHeightCtl.text, '8');
      expect(offset.distanceCtl.text, '66');
      expect(find.textContaining('View Triangle · Run 20'), findsOneWidget);
      offset.angleCtl.text = '30';
      offset.calculate();
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pump(const Duration(milliseconds: 450));
      await tap(find.text('Parallel'));

      Finder field(TextEditingController controller) => find.ancestor(
          of: find.byWidgetPredicate((widget) =>
              widget is TextField && widget.controller == controller),
          matching: find.byType(GestureDetector)).first;
      await tap(field(offset.parallelPipeCountCtl));
      final keypad = tester.widget<NumericInputKeypad>(find.byType(NumericInputKeypad));
      keypad.onTap('3');
      keypad.onTap('✔');
      keypad.onTap('2');
      keypad.onTap('✔');
      await tester.pump();
      expect(find.byType(NumericInputKeypad), findsNothing);
      expect(offset.parallelPipeCountCtl.text, '3');
      expect(offset.parallelSpacingCtl.text, '2');
      await tap(find.byKey(ValueKey('offset-rack-direction-$direction')));
      await tap(find.text('SHOW RESULTS'));
      final rack = tester.element(find.byType(RackBuilderScreen)).read<RackState>();
      expect(rack.offsetDirectionSign, direction);
      expect(rack.offsetLayoutDirection, OffsetLayoutDirection.pastObstruction);
      expect(rack.allConduits, hasLength(3));
      Finder pipe(int number) => find.byWidgetPredicate((widget) =>
          widget is Semantics && widget.properties.label == 'Pipe $number, 1/2"');
      expect(tester.getCenter(pipe(1)).dx, direction == -1
          ? greaterThan(tester.getCenter(pipe(3)).dx)
          : lessThan(tester.getCenter(pipe(3)).dx));
      await tap(pipe(3));
      expect(rack.selectedPipeIndex, 2);
      final selected = rack.allConduits.last;
      final picture = find.byKey(const ValueKey('rack-result-picture'));
      for (final mark in [selected.markA, selected.markB]) {
        expect(find.descendant(of: picture,
            matching: find.text(RackState.inchFmt(mark))), findsOneWidget);
      }
      if (direction == 1) {
        rack.addBendSegment('First bend', 90, 60);
        rack.addFittingSegment('Pull point', 0);
        rack.addBendSegment('Next bend', 22.5, 60);
        await tester.pump();
        await tap(find.text('H'));
        expect(find.text('Degrees'), findsOneWidget);
        expect(find.text('22.5°'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }

  for (final rolling in [false, true]) {
    testWidgets('new offset highlights Distance first: rolling=$rolling', (tester) async {
      await phone(tester);
      final rack = RackState();
      addTearDown(rack.dispose);
      await mountOffset(tester, rack, count: 3, direction: -1);
      final next = find.byKey(const ValueKey('rack-result-next-bend'));
      await tester.ensureVisible(next);
      await tester.tap(next);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.ensureVisible(find.text('Offsets'));
      await tester.tap(find.text('Offsets'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text(rolling ? 'Rolling Offset' : 'Standard Offset'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      final dynamic state = tester.state(find.byType(RackBuilderScreen));
      final TextEditingController distance = rolling
          ? state.rollingDistanceCtl : state.offsetDistanceCtl;
      final field = tester.widget<TextField>(find.byWidgetPredicate(
          (w) => w is TextField && w.controller == distance));
      expect(field.decoration!.enabledBorder!.borderSide.color,
          kGreen);
      expect(find.byType(NumericInputKeypad), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }

  for (final direction in [0, 2]) {
    testWidgets('legacy rolling direction $direction always has a valid picture asset', (tester) async {
      await phone(tester);
      final rack = RackState();
      addTearDown(rack.dispose);
      await mountOffset(tester, rack, count: 3, direction: direction, rolling: true);
      final image = tester.widget<Image>(find.byKey(const ValueKey('rack-offset-photo')));
      expect((image.image as AssetImage).assetName, isNotEmpty);
      expect(find.byKey(const ValueKey('rack-result-picture')), findsOneWidget);
      expect(tester.takeException(), isNull);
      final saved = rack.captureResult({'view': 'rollingOffset'});
      final edited = RackState.fromSavedResult(saved);
      addTearDown(edited.dispose);
      await tester.pumpWidget(MaterialApp(builder: phoneInsets, home: ChangeNotifierProvider.value(
          value: edited, child: RackBuilderScreen(key: UniqueKey(), editingResult: saved))));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.ensureVisible(find.text('CONTINUE'));
      await tester.tap(find.text('CONTINUE'));
      await tester.pump();
      expect(find.text('Choose Left or Right for the rolling offset, then continue.'), findsOneWidget);
      expect(find.text('ROLLING OFFSET MEASUREMENTS'), findsOneWidget);
      final left = find.descendant(of: find.byKey(const ValueKey('rack-offset-directions')),
          matching: find.text('➜')).first;
      await tester.ensureVisible(left);
      await tester.tap(left);
      await tester.pump();
      expect(edited.offsetDirectionSign, -1);
      await tester.ensureVisible(find.text('CONTINUE'));
      await tester.tap(find.text('CONTINUE'));
      await tester.pump();
      expect(find.text('ROLLING OFFSET MEASUREMENTS'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }

  for (final rolling in [false, true]) {
    for (final direction in [-1, 1]) {
      for (final screenHeight in [852.0, 1100.0]) {
        testWidgets('right-end tape keeps direction-aware marks and fills card: rolling=$rolling direction=$direction height=$screenHeight', (tester) async {
          await phone(tester);
          tester.view.physicalSize = Size(393, screenHeight);
          final rack = RackState();
          addTearDown(rack.dispose);
          await mountOffset(tester, rack, count: 5, direction: direction, rolling: rolling);
          expect(rack.selectedPipeIndex, 0);
          if (rolling) {
            final first = find.byWidgetPredicate((w) => w is Semantics &&
                w.properties.label == 'Pipe 1, 3/4"');
            final last = find.byWidgetPredicate((w) => w is Semantics &&
                w.properties.label == 'Pipe 5, 3/4"');
            expect(tester.getCenter(first).dx, greaterThan(tester.getCenter(last).dx));
          }
          final reference = rack.allConduits.first;
          expect(reference.measureFromTail, isFalse);
          expect(rack.graduationForPipe(0), 0);
          final topDot = tester.widget<Container>(
              find.byKey(const ValueKey('rack-result-photo-dot-0')));
          expect((topDot.decoration as BoxDecoration).color, const Color(0xFFE53935));
          for (var i = 1; i < rack.allConduits.length; i++) {
            final previous = rack.allConduits[i - 1];
            final current = rack.allConduits[i];
            final decreases = rolling && direction == -1;
            expect(current.markA, decreases ? lessThan(previous.markA) : greaterThan(previous.markA));
            expect(current.markB, decreases ? lessThan(previous.markB) : greaterThan(previous.markB));
            // The same physical points read in reverse order from the other
            // end of equal-length conduit: left-end distance = cut - right mark.
            expect(current.ol - current.markA, decreases ? greaterThan(previous.ol - previous.markA) : lessThan(previous.ol - previous.markA));
            expect(current.ol - current.markB, decreases ? greaterThan(previous.ol - previous.markB) : lessThan(previous.ol - previous.markB));
          }
          final picture = find.byKey(const ValueKey('rack-result-picture'));
          await tester.ensureVisible(picture);
          await tester.pump(const Duration(milliseconds: 350));
          final rect = tester.getRect(picture);
          final photo = tester.getRect(find.byKey(const ValueKey('rack-offset-photo')));
          final tapePipe = tester.getRect(find.byKey(const ValueKey('rack-offset-measuring-pipe')));
          final button = tester.getRect(find.byKey(const ValueKey('rack-result-next-bend')));
          expect(photo.top, greaterThanOrEqualTo(rect.top + 8));
          expect(photo.bottom, lessThan(tapePipe.top));
          expect(tapePipe.height, 28);
          expect(button.top - rect.bottom, closeTo(8, .01));
          if (screenHeight == 1100) {
            expect(rect.height, greaterThan(350));
            if (direction == 1) await screenshot(tester,
                rolling ? 'rolling_right_tape_dec6' : 'offset_right_tape_dec6');
          }
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 5));
        });
      }
    }
  }

  for (final count in [1, 2, 3, 5, 6, 7]) {
    for (final direction in [-1, 1]) {
      testWidgets('$count offset pipes direction $direction keep last pipe at outside of photo', (tester) async {
        await phone(tester);
        final rack = RackState();
        addTearDown(rack.dispose);
        await mountOffset(tester, rack, count: count, direction: direction);
        final originalMarks = [for (final p in rack.allConduits) [p.markA, p.markB, p.ol]];
        final pipe = find.byWidgetPredicate((w) => w is Semantics &&
            w.properties.label == 'Pipe $count, 3/4"');
        if (count > 1) {
          final firstPipe = find.byWidgetPredicate((w) => w is Semantics &&
              w.properties.label == 'Pipe 1, 3/4"');
          final firstX = tester.getCenter(firstPipe).dx;
          final lastX = tester.getCenter(pipe).dx;
          expect(firstX, direction == -1 ? greaterThan(lastX) : lessThan(lastX));
          await tester.ensureVisible(firstPipe);
          await tester.tap(firstPipe);
          await tester.pump();
          expect(rack.selectedPipeIndex, 0);
          const firstSlot = 0;
          final firstDot = tester.widget<Container>(find.byKey(ValueKey('rack-result-photo-dot-$firstSlot')));
          expect((firstDot.decoration as BoxDecoration).color, const Color(0xFFE53935));
        }
        await tester.ensureVisible(pipe);
        await tester.tap(pipe);
        await tester.pump();
        expect(rack.selectedPipeIndex, count - 1);
        expect([for (final p in rack.allConduits) [p.markA, p.markB, p.ol]], originalMarks);
        final selected = rack.allConduits.last;
        // Both displayed mark values come from the actual selected conduit.
        final picture = find.byKey(const ValueKey('rack-result-picture'));
        expect(find.descendant(of: picture,
            matching: find.text(RackState.inchFmt(selected.markA))), findsOneWidget);
        expect(find.descendant(of: picture,
            matching: find.text(RackState.inchFmt(selected.markB))), findsOneWidget);
        final expectedSlot = count == 1 ? 1 : 2;
        for (var slot = 0; slot < 3; slot++) {
          final dot = tester.widget<Container>(find.byKey(ValueKey('rack-result-photo-dot-$slot')));
          expect((dot.decoration as BoxDecoration).color,
              slot == expectedSlot ? const Color(0xFFE53935) : Colors.white38);
        }
        expect(find.byKey(const ValueKey('rack-offset-picture-pipes')), findsNothing);
        if (count == 5 && direction == -1) {
          await tester.ensureVisible(picture);
          await tester.pump(const Duration(milliseconds: 350));
          final pictureRect = tester.getRect(picture);
          final marks = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_MarksCard');
          final actions = find.byKey(const ValueKey('rack-result-next-bend'));
          final tipsContainer = find.ancestor(of: find.text('Show tips'),
              matching: find.byType(Container)).first;
          final tipsBorder = find.descendant(of: tipsContainer,
              matching: find.byType(DecoratedBox)).first;
          expect(pictureRect.top - tester.getRect(marks).bottom, closeTo(8, .01));
          expect(tester.getRect(actions).top - pictureRect.bottom, closeTo(8, .01));
          expect(tester.getRect(tipsBorder).top - tester.getRect(actions).bottom, closeTo(8, .01));
          await screenshot(tester, 'offset_dec6_results');
          await tester.tap(find.text('Show tips'));
          await tester.pump();
          expect(find.textContaining('The label above the picture'), findsNothing);
          expect(find.textContaining('Open Strut → Add strut'), findsNothing);
          expect(find.textContaining('hold and drag a strut to move it.'), findsOneWidget);
          expect(find.textContaining('Tap H to open the Hub'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      });
    }
  }

  for (final rolling in [false, true]) {
    for (final fullStick in [false, true]) {
      testWidgets('offset entry follows visible field order and dismisses keypad: rolling=$rolling full=$fullStick', (tester) async {
        await phone(tester);
        final source = RackState();
        addTearDown(source.dispose);
        await mountOffset(tester, source, count: 5, direction: -1, rolling: rolling);
        source.setFullStick(fullStick);
        final saved = source.captureResult({'view': rolling ? 'rollingOffset' : 'offset'});
        final rack = RackState.fromSavedResult(saved);
        addTearDown(rack.dispose);
        await tester.pumpWidget(MaterialApp(builder: phoneInsets, home: ChangeNotifierProvider.value(
          value: rack, child: RackBuilderScreen(key: UniqueKey(), editingResult: saved))));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        final state = tester.state(find.byType(RackBuilderScreen)) as dynamic;
        final TextEditingController distance = rolling ? state.rollingDistanceCtl : state.offsetDistanceCtl;
        final TextEditingController height = rolling ? state.rollingVerticalCtl : state.offsetHeightCtl;
        final TextEditingController angle = rolling ? state.rollingAngleCtl : state.offsetAngleCtl;
        final TextEditingController overall = rolling ? state.rollingOverallCtl : state.offsetOverallCtl;
        height.clear();
        angle.clear();
        overall.clear();
        if (rolling) state.rollingHorizontalCtl.clear();
        await tester.pump();
        final field = find.byWidgetPredicate((w) => w is TextField && w.controller == distance);
        await tester.ensureVisible(field);
        await tester.tap(find.ancestor(of: field,
            matching: find.byType(GestureDetector)).first);
        await tester.pump();
        Future<void> enter(String value) async {
          tester.widget<NumericInputKeypad>(find.byType(NumericInputKeypad)).onTap(value);
          tester.widget<NumericInputKeypad>(find.byType(NumericInputKeypad)).onTap('✔');
          await tester.pump();
        }
        await enter('85');
        expect(distance.text, '85"');
        await enter('8');
        expect(height.text, '8"');
        if (rolling) await enter('6');
        await enter('30°');
        expect(angle.text, '30°');
        expect(distance.text, '85"'); // Angle must not reopen/clear Distance.
        if (!fullStick) {
          expect(find.byType(NumericInputKeypad), findsOneWidget);
          await enter('110');
          expect(overall.text, '110"');
        }
        expect(find.byType(NumericInputKeypad), findsNothing);
        expect(find.text('CONTINUE').hitTestable(), findsOneWidget);
        // Editing an already-complete form must not reopen or clear the next
        // populated field. This is the real-world path the sequential test missed.
        await tester.ensureVisible(field);
        await tester.tap(find.ancestor(of: field,
            matching: find.byType(GestureDetector)).first);
        await tester.pump();
        await enter('90');
        expect(find.byType(NumericInputKeypad), findsNothing);
        expect(distance.text, '90"');
        expect(height.text, '8"');
        expect(angle.text, '30°');
        expect(find.text('CONTINUE').hitTestable(), findsOneWidget);
        if (!fullStick) {
          final lengthField = find.byWidgetPredicate((w) => w is TextField && w.controller == overall);
          await tester.ensureVisible(lengthField);
          await tester.tap(find.ancestor(of: lengthField,
              matching: find.byType(GestureDetector)).first);
          await tester.pump();
          final dynamic toggle = tester.widget(find.byWidgetPredicate(
              (w) => w.runtimeType.toString() == '_FullStickToggle'));
          toggle.onChanged(true);
          await tester.pump();
          expect(rack.isFullStick, isTrue);
          expect(find.byType(NumericInputKeypad), findsNothing);
          expect(find.text('CONTINUE').hitTestable(), findsOneWidget);
        }
        expect(find.text(rolling ? 'ROLLING OFFSET MEASUREMENTS' : 'OFFSET MEASUREMENTS'), findsOneWidget);
        final arrows = find.descendant(
            of: find.byKey(const ValueKey('rack-offset-directions')),
            matching: find.text('➜'));
        if (!rolling && fullStick) {
          await screenshot(tester, 'offset_dec6_inputs');
        }
        await tester.ensureVisible(arrows.last);
        await tester.tap(arrows.last);
        await tester.pump();
        expect(rack.offsetDirectionSign, 1);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      });
    }
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/collapsible_tips_bar.dart';
import 'package:pipe_and_wire_clean/back_to_back_90_2.dart';
import 'package:pipe_and_wire_clean/kick_90.dart';
import 'package:pipe_and_wire_clean/saddle_bend_screen.dart';
import 'package:pipe_and_wire_clean/bender_starting_point_screen.dart';
import 'package:pipe_and_wire_clean/offset_starting_point_screen.dart';
import 'package:pipe_and_wire_clean/radius_arc_finder_screen.dart';
import 'package:pipe_and_wire_clean/pipe_and_box_fill.dart';
import 'package:pipe_and_wire_clean/feeder_calculator.dart';
import 'package:pipe_and_wire_clean/keypad_5.dart' show NumericInputKeypad;
import 'package:pipe_and_wire_clean/keypad_6.dart' show AlphaInputKeypad;

void main() {
  testWidgets('Radius Arc Finder opens measurements on a method tap', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RadiusArcFinderScreen()));
    expect(find.text('Next'), findsNothing);
    for (final (method, measurement) in [
      ('Inside Arc', 'Across (chord line)'),
      ('Diameter', 'Full Diameter'),
      ('Circumference', 'Circumference'),
      ('Outside Arc', 'X (Tangent Distance)'),
    ]) {
      await tester.tap(find.text(method));
      await tester.pump();
      expect(find.text(measurement), findsOneWidget);
      expect(find.text('Calculate'), findsOneWidget);
      await tester.tap(find.text('1. SELECT METHOD'));
      await tester.pump();
    }
    expect(tester.takeException(), isNull);
  });

  for (final screen in <Widget>[
    const BackToBack90ScreenV2(), const Kick90Screen(),
    const BenderStartingPointScreen(), const SaddleBendScreen(),
  ]) {
  testWidgets('${screen.runtimeType} custom bender keypads clear the gesture bar', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    await tester.pumpWidget(MaterialApp(home: screen));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Select Pipe Size'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('1/2"'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.ensureVisible(find.text('Create / Edit Custom Bender'));
    await tester.tap(find.text('Create / Edit Custom Bender'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(NumericInputKeypad), findsOneWidget);
    expect(tester.getRect(find.byType(NumericInputKeypad)).bottom, lessThanOrEqualTo(810));
    final save = find.text('Save Custom Bender');
    await tester.ensureVisible(save);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(save);
    await tester.pump();
    expect(find.byType(AlphaInputKeypad), findsOneWidget);
    expect(tester.getRect(find.byType(AlphaInputKeypad)).bottom, lessThanOrEqualTo(810));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });
  }

  testWidgets('Offset measurements keypad clears the iPhone gesture bar', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    await tester.pumpWidget(const MaterialApp(home: OffsetStartingPointScreen()));
    await tester.pump();
    for (final label in ['SKIP BENDER INFO', 'Full', 'YES']) {
      final button = find.text(label);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump(const Duration(milliseconds: 350));
    }
    final row = find.ancestor(of: find.text('Offset Height'), matching: find.byType(Row)).first;
    final field = find.descendant(of: row, matching: find.byType(TextField));
    await tester.ensureVisible(field);
    await tester.tapAt(tester.getCenter(field));
    await tester.pump();
    final keypad = find.byType(NumericInputKeypad);
    expect(keypad, findsOneWidget);
    expect(tester.getBottomLeft(keypad).dy, lessThanOrEqualTo(810));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });

  for (final screen in <Widget>[
    const BackToBack90ScreenV2(), const Kick90Screen(), const SaddleBendScreen(),
    const BenderStartingPointScreen(), const OffsetStartingPointScreen(),
    const RadiusArcFinderScreen(), const PipeAndBoxFill(), const UnifiedFeederCalculator(),
  ]) {
    testWidgets('${screen.runtimeType} has collapsed, reversible shared tips', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pump(const Duration(milliseconds: 500));
      final bar = find.byType(CollapsibleTipsBar);
      expect(bar, findsOneWidget);
      final closedHeight = tester.getSize(bar).height;
      expect(find.text('Hide tips'), findsNothing);
      await tester.tap(find.descendant(of: bar, matching: find.byType(InkWell)).first);
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byTooltip('Hide tips'), findsOneWidget);
      expect(tester.getSize(bar).height, greaterThan(closedHeight));
      await tester.tap(find.byTooltip('Hide tips'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.getSize(bar).height, closedHeight);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 8));
    });
  }
}

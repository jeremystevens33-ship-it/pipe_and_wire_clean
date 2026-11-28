import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/rack_builder_11.dart';
import 'package:pipe_and_wire_clean/expanded_rack_view.dart';
import 'package:pipe_and_wire_clean/keypad_5.dart' show NumericInputKeypad;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('regular down 90 offers Wall view without a change-plane kick', (tester) async {
    tester.view.physicalSize = const Size(430, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rack = RackState();
    addTearDown(rack.dispose);
    rack.setPipeProgressionOffsets([0, 4, 8, 12], sizes: ['2"', '2"', '2"', '2"']);
    rack.addStraightSegment(240);
    rack.addBendSegment('90 Down', 90, 100, stub: 60, leg: 40,
      direction: 'down', multiplier: 4);
    rack.addFittingSegment('Panel', 0);
    await tester.pumpWidget(MaterialApp(home: ExpandedRackView(rack: rack, strutLength: 20)));
    expect(find.text('Wall'), findsOneWidget);
    await tester.tap(find.text('Wall'));
    await tester.pump();
    expect(find.byKey(const ValueKey('rack-wall-elevation')), findsOneWidget);
    final wall = find.byKey(const ValueKey('rack-wall-elevation'));
    final drawing = TestRecordingCanvas();
    tester.widget<CustomPaint>(wall).painter!.paint(drawing, tester.getSize(wall));
    final panel = drawing.invocations.map((record) => record.invocation)
        .singleWhere((call) => call.memberName == #drawRect &&
            (call.positionalArguments[1] as Paint).style == PaintingStyle.stroke)
        .positionalArguments.first as Rect;
    expect(panel.height, greaterThan(panel.width));
    expect(tester.takeException(), isNull);
  });

  testWidgets('an empty rack can reach Rack Files through H', (tester) async {
    final rack = RackState();
    addTearDown(rack.dispose);
    await tester.pumpWidget(MaterialApp(home: ChangeNotifierProvider.value(
      value: rack, child: const RackBuilderScreen())));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('H'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('rack-hub-files')));
    await tester.pump(); await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Open Saved Rack'), findsOneWidget);
    expect(find.text('Open Rack File'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });

  for (final removing in [false, true]) {
  for (final choice in ['Cancel', 'Keep end position', 'Change run length']) {
    testWidgets('straight ${removing ? 'removal' : 'edit'} explicitly handles downstream layout: $choice', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final rack = RackState()..addStraightSegment(120)..addStraightSegment(120);
      addTearDown(rack.dispose);
      await tester.pumpWidget(MaterialApp(home: ChangeNotifierProvider.value(
        value: rack, child: const RackBuilderScreen())));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('H'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('hub-step-menu-2')));
      await tester.pump(); await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text(removing ? 'Remove Step' : 'Edit Length'));
      await tester.pump();
      if (!removing) {
      final dynamic state = tester.state(find.byType(RackBuilderScreen));
      state.straightRunLengthCtl.text = '100';
      tester.widget<NumericInputKeypad>(find.byType(NumericInputKeypad)).onTap('✔');
      }
      await tester.pump(); await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Change section or whole run?'), findsOneWidget);
      expect(find.textContaining('all later bends and the ending box'), findsOneWidget);
      await tester.tap(find.text(choice));
      await tester.pump(); await tester.pump(const Duration(milliseconds: 350));
      if (removing && choice != 'Cancel') {
        expect(rack.runSequence, hasLength(1));
      } else {
        expect(rack.runSequence[1].length, choice == 'Cancel' ? 120 : 100);
      }
      expect(rack.runSequence[0].length, choice == 'Keep end position' ? (removing ? 240 : 140) : 120);
      expect(rack.totalRunLength, choice == 'Change run length' ? (removing ? 120 : 220) : 240);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
    });
  }
  }
}

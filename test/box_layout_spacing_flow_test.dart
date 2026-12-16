import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/box_layout_mode.dart';
import 'package:pipe_and_wire_clean/rack_state.dart' show ConduitData;

Future<void> tapText(WidgetTester t, String text) async {
  final target = find.text(text).first;
  await t.ensureVisible(target);
  await t.tap(target);
  await t.pump();
}

Future<void> results(WidgetTester t) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(MaterialApp(
      home: BoxLayoutModeScreen(prePopulatedConduits: [
    ConduitData(size: '1', conduitType: BoxLayoutConduitType.emt),
    ConduitData(size: '2', conduitType: BoxLayoutConduitType.emt),
  ], preCalculatedCenterToCenter: 4)));
  await t.pump();
  await tapText(t, '1');
  await tapText(t, '6');
  await tapText(t, '✓');
  expect(find.byKey(const ValueKey('box-expand-layout')), findsOneWidget);
}

Future<void> editSpace(WidgetTester t) async {
  await t.ensureVisible(find.text('Space'));
  await t.longPress(find.text('Space'));
  await t.pump();
  expect(find.text('Cancel edit'), findsNothing);
  final close = find.byKey(const ValueKey('box-spacing-cancel'));
  expect(close.hitTestable(), findsOneWidget);
  expect(
      t.getCenter(close).dy,
      closeTo(
          t.getCenter(find.byKey(const ValueKey('box-spacing-clear-gap'))).dy,
          .01));
  expect(find.byKey(const ValueKey('box-expand-layout')), findsNothing);
}

void main() {
  testWidgets('Results tips unfold below Expand Box View and scroll inside',
      (t) async {
    await results(t);
    final expand = find.byKey(const ValueKey('box-expand-layout'));
    final frame = find.byKey(const ValueKey('box-calculator-frame'));
    final toggle = find.byKey(const ValueKey('box-main-tips-toggle'));
    final panel = find.byKey(const ValueKey('box-main-tips-scroll'));
    final details = find.byKey(const ValueKey('box-main-tips-text'));

    final closedFrame = t.getRect(frame);
    final closedToggle = t.getRect(toggle);
    expect(closedToggle.top, greaterThan(t.getBottomLeft(expand).dy));
    expect(panel, findsNothing);

    await t.tap(toggle);
    await t.pump();
    final openedFrame = t.getRect(frame);
    expect(openedFrame.bottom, greaterThan(closedFrame.bottom));
    expect(t.getRect(toggle), closedToggle);
    expect(t.getTopLeft(panel).dy, greaterThanOrEqualTo(closedToggle.bottom));
    expect(t.getBottomLeft(panel).dy, lessThan(openedFrame.bottom));
    expect(t.widget<Text>(details).data, contains('Pull the tape once'));
    expect(t.widget<Text>(details).data, contains('from the back of the box'));

    final scroll = t.state<ScrollableState>(
      find.descendant(of: panel, matching: find.byType(Scrollable)));
    expect(scroll.position.maxScrollExtent, greaterThan(0));
    await t.drag(panel, const Offset(0, -90));
    await t.pump();
    expect(scroll.position.pixels, greaterThan(0));
    expect(t.getRect(frame), openedFrame);
    expect(t.getRect(toggle), closedToggle);

    await t.tap(toggle);
    await t.pump();
    expect(panel, findsNothing);
    expect(t.getRect(frame), closedFrame);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Box-first setup waits for an explicit conduit choice', (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(const MaterialApp(home: BoxLayoutModeScreen()));
    await t.pump();
    for (final label in ['Box', '2', '4', '✓']) {
      await tapText(t, label);
    }
    final emt = find.byKey(const ValueKey('box-first-conduit-emt'));
    final rmc = find.byKey(const ValueKey('box-first-conduit-grc'));
    final strutSheet = find.byKey(const ValueKey('box-strut-sheet-frame'));
    expect(emt.hitTestable(), findsOneWidget);
    expect(rmc.hitTestable(), findsOneWidget);
    expect(strutSheet, findsNothing);
    expect(find.text('✓'), findsNothing);
    await tapText(t, 'RMC');
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(strutSheet, findsOneWidget);
    final done = find.byKey(const ValueKey('box-strut-done'));
    await t.ensureVisible(done);
    await t.pump();
    expect(done.hitTestable(), findsOneWidget);
    await t.tap(done);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('RMC'), findsOneWidget);
    expect(find.text('Enter number of pipes'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('fractional spacing does not shrink the calculator sideways', (t) async {
    await results(t);
    await editSpace(t);
    await tapText(t, 'C');
    await tapText(t, '2');
    Rect calculatorRect() => t.getRect(find.descendant(
      of: find.byKey(const ValueKey('box-fit-calculator')),
      matching: find.byType(Container)).first);
    final wholeNumber = calculatorRect();
    expect(wholeNumber.width, closeTo(390, 1));
    await tapText(t, '1/16');
    final fractional = calculatorRect();
    expect(fractional.left, closeTo(wholeNumber.left, .1));
    expect(fractional.width, closeTo(wholeNumber.width, .1));
    expect(find.textContaining('Space:'), findsNothing);
    await tapText(t, 'Box');
    expect(find.text('Enter total box width'), findsOneWidget);
    final confirmation = find.text('(tap ✓)');
    final emtBeforeWidth = t.getRect(find.text('EMT'));
    await tapText(t, '2');
    final entry = find.byKey(const ValueKey('box-active-input-value'));
    expect(t.getCenter(entry).dx, greaterThan(t.getCenter(confirmation).dx));
    expect(t.getCenter(entry).dy, closeTo(t.getCenter(confirmation).dy, .01));
    expect(t.getRect(find.text('EMT')), emtBeforeWidth);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
      'reset lights only type; an undersized box after spacing stays editable',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(const MaterialApp(home: BoxLayoutModeScreen()));
    await t.pump();
    bool lit(String label) {
      final container = t.widget<Container>(find
          .ancestor(
              of: find.text(label).first, matching: find.byType(Container))
          .first);
      return (container.decoration! as BoxDecoration).gradient!.colors.first ==
          const Color(0xFFE24E47);
    }

    await t.tap(find.byIcon(Icons.refresh));
    await t.pump();
    expect(lit('EMT'), isTrue);
    expect(lit('Box'), isFalse);
    await tapText(t, 'Box');
    await tapText(t, '8');
    await tapText(t, '✓');
    await tapText(t, '#');
    await tapText(t, '2');
    await tapText(t, '✓');
    await tapText(t, '1"');
    await tapText(t, '2"');
    await tapText(t, '✓');
    await tapText(t, '8');
    await tapText(t, '✓');
    expect(lit('Box'), isTrue);
    expect(find.byKey(const ValueKey('box-spacing-clear-gap')), findsNothing);
    await tapText(t, 'Box');
    await tapText(t, 'C');
    await tapText(t, '2');
    await tapText(t, '0');
    await tapText(t, '✓');
    expect(find.byKey(const ValueKey('box-results-done')), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Box confirms its displayed width after returning from Space',
      (t) async {
    await results(t);
    await editSpace(t);
    await tapText(t, 'Box');
    await tapText(t, '✓');
    expect(find.text('✓'), findsNothing,
        reason: 'Saved box width should confirm without retyping');
    await editSpace(t);
    await tapText(t, 'C');
    await tapText(t, '2');
    await tapText(t, '✓');
    await tapText(t, 'Box');
    await tapText(t, 'C');
    await tapText(t, '2');
    await tapText(t, '4');
    await tapText(t, '✓');
    expect(find.text('✓'), findsNothing);
    expect(find.byKey(const ValueKey('box-expand-layout')), findsOneWidget);
    await editSpace(t);
    await tapText(t, 'C');
    await tapText(t, '3');
    await tapText(t, '0');
    await tapText(t, '✓');
    await tapText(t, 'Box');
    await tapText(t, 'C');
    await tapText(t, '4');
    await tapText(t, '0');
    await tapText(t, '✓');
    expect(find.text('✓'), findsNothing,
        reason: 'A larger replacement box must recover from a fit warning');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Box can be completed after revisiting Space before first results',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(const MaterialApp(home: BoxLayoutModeScreen()));
    await t.pump();
    await tapText(t, '#');
    await tapText(t, '2');
    await tapText(t, '✓');
    await tapText(t, '1"');
    await tapText(t, '2"');
    await tapText(t, '✓');
    await tapText(t, '2');
    await tapText(t, '✓');
    await tapText(t, 'Space');
    await tapText(t, 'C');
    await tapText(t, '3');
    await tapText(t, '✓');
    await tapText(t, 'Box');
    await tapText(t, '1');
    await tapText(t, '8');
    await tapText(t, '✓');
    expect(find.byKey(const ValueKey('box-results-done')), findsOneWidget);
    expect(find.text('✓'), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('first layout can enter center-to-center spacing before results',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(390, 720);
    t.view.devicePixelRatio = 1;
    t.view.padding = const FakeViewPadding(bottom: 34);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPadding);
    await t.pumpWidget(const MaterialApp(home: BoxLayoutModeScreen()));
    await t.pump();
    await tapText(t, '#');
    await tapText(t, '2');
    await tapText(t, '✓');
    await tapText(t, '1"');
    await tapText(t, '2"');
    await tapText(t, '✓');
    expect(
        find.byKey(const ValueKey('box-spacing-center-pitch')), findsOneWidget);
    expect(find.text('Enter clear space between pipes').hitTestable(), findsOneWidget);
    expect(find.text('✓').hitTestable(), findsOneWidget);
    expect(find.byKey(const ValueKey('box-pinned-tips')), findsNothing);
    double calculatorWidth() => t
        .getRect(find
            .descendant(
                of: find.byKey(const ValueKey('box-fit-calculator')),
                matching: find.byType(Container))
            .first)
        .width;
    await t.tap(find.byKey(const ValueKey('box-spacing-center-pitch')));
    await t.pump();
    expect(find.text('Enter center-to-center spacing').hitTestable(), findsOneWidget);
    await tapText(t, '4');
    final firstEntryWidth = calculatorWidth();
    await tapText(t, '✓');
    await tapText(t, '1');
    await tapText(t, '6');
    await tapText(t, '✓');
    expect(find.text('C-C: 4"'), findsOneWidget);
    expect(find.text('✓'), findsNothing);
    await t.ensureVisible(find.byKey(const ValueKey('box-results-done')));
    await t.tap(find.byKey(const ValueKey('box-results-done')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Saved to MR 1, including all rows. Tap MR to reopen.'),
        findsOneWidget);
    ScaffoldMessenger.of(t.element(find.byType(BoxLayoutModeScreen)))
        .removeCurrentSnackBar();
    await t.pump();
    await tapText(t, 'TO THE RACK');
    await t.pump(const Duration(seconds: 1));
    expect(
        find.byKey(const ValueKey('rack-box-layout-handoff')), findsOneWidget);
    expect(
        find.textContaining('Choose your bender to continue.'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('rack-back-to-box-layout')));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('rack-box-layout-handoff')), findsNothing);
    expect(find.text('C-C: 4"'), findsOneWidget);
    await editSpace(t);
    expect(calculatorWidth(), closeTo(firstEntryWidth, 1),
        reason:
            'Reopening Space should not add rows that narrow the calculator');
    await t.tap(find.byKey(const ValueKey('box-spacing-cancel')));
    await t.pump();
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'long-press Space can confirm the displayed saved value without retyping',
      (t) async {
    await results(t);
    await editSpace(t);
    await tapText(t, '✓');
    expect(find.byKey(const ValueKey('box-spacing-clear-gap')), findsNothing);
    expect(find.text('✓'), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'long-press Space accepts a replacement clear gap and returns to results',
      (t) async {
    await results(t);
    await editSpace(t);
    await tapText(t, '2');
    await tapText(t, '✓');
    expect(find.text('Space: 2"'), findsOneWidget);
    expect(find.text('✓'), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Space switches entry mode and fractional pitch survives cancel and re-confirm',
      (t) async {
    await results(t);
    await editSpace(t);
    await tapText(t, 'Space');
    await tapText(t, '3');
    await tapText(t, '1/2');
    await tapText(t, '✓');
    expect(find.text('C-C: 3 1/2"'), findsOneWidget);
    await editSpace(t);
    await tapText(t, 'C');
    await tapText(t, '6');
    await t.tap(find.byKey(const ValueKey('box-spacing-cancel')));
    await t.pump();
    expect(find.text('C-C: 3 1/2"'), findsOneWidget);
    await editSpace(t);
    await tapText(t, '✓');
    expect(find.text('C-C: 3 1/2"'), findsOneWidget);
    expect(find.text('✓'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(const MaterialApp(home: BoxLayoutModeScreen()));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await tapText(t, 'MR');
    expect(find.text('C-C: 3 1/2"'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'overlapping center spacing stays editable and a correction returns to results',
      (t) async {
    await results(t);
    await editSpace(t);
    await t.tap(find.byKey(const ValueKey('box-spacing-center-pitch')));
    await t.pump();
    await tapText(t, '1');
    await tapText(t, '✓');
    expect(
        find.byKey(const ValueKey('box-spacing-entry-error')), findsOneWidget);
    expect(find.textContaining('Pipes would overlap'), findsOneWidget);
    await tapText(t, 'C');
    await tapText(t, '4');
    await tapText(t, '✓');
    expect(find.text('C-C: 4"'), findsOneWidget);
    expect(find.text('✓'), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('zero clear gap is still accepted as an explicit value',
      (t) async {
    await results(t);
    await editSpace(t);
    await tapText(t, '0');
    await tapText(t, '✓');
    expect(find.text('Space: 0"'), findsOneWidget);
    expect(find.text('✓'), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}

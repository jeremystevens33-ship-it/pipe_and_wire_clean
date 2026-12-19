import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/feet_inch_fraction_calculator.dart';
import 'package:pipe_and_wire_clean/collapsible_tips_bar.dart';
import 'package:pipe_and_wire_clean/pipe_and_box_fill.dart';

void main() {
  testWidgets('History preserves equations, steps and exact recalled answers',
      (t) async {
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
                padding: const EdgeInsets.only(bottom: 34),
                viewPadding: const EdgeInsets.only(bottom: 34)),
            child: child!),
        home: const FeetInchFractionCalculator()));
    final keypad = t.widget<RulerPad>(find.byType(RulerPad));
    for (final key in ['12', '+', '10', '%', '×', '2', '✓']) {
      keypad.onKey!(key);
    }
    await t.pump();
    expect(find.text('26.4"'), findsOneWidget);
    await t.tap(find.byTooltip('Calculation history'));
    await t.pumpAndSettle();
    expect(t.getRect(find.byKey(const ValueKey('history-panel'))).bottom,
        lessThanOrEqualTo(844 - 34));
    expect(find.text('12" + 10% × 2"'), findsOneWidget);
    await t.tap(find.text('= 26.4"  ·  Recall'));
    await t.pumpAndSettle();
    expect(find.text('12" + 10% = 13.2"'), findsOneWidget);
    expect(find.text('13.2" × 2" = 26.4"'), findsOneWidget);
    await t.tap(find.text('Recall answer'));
    await t.pumpAndSettle();
    for (final key in ['+', '1/8', '✓']) {
      keypad.onKey!(key);
    }
    await t.pump();
    expect(find.text('26.525"'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('larger calculator labels fit a narrow screen with scaled text',
      (t) async {
    t.view.physicalSize = const Size(320, 568);
    addTearDown(t.view.resetPhysicalSize);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetDevicePixelRatio);
    t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(t.view.resetPadding);
    await t.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data:
            MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.5)),
        child: child!,
      ),
      home: const FeetInchFractionCalculator(),
    ));

    double? fontSize(String label) =>
        t.widget<Text>(find.text(label)).style?.fontSize;
    expect(fontSize('Feet'), 19);
    expect(fontSize('12'), 22);
    expect(fontSize('15/16'), 17);
    expect(fontSize('✓'), 25);

    final keypad = t.widget<RulerPad>(find.byType(RulerPad));
    for (var digit = 0; digit < 16; digit++) {
      keypad.onKey!('1');
    }
    await t.pump();
    final measurement = find.text('1111111111111111"');
    expect(t.widget<Text>(measurement).style?.fontSize, 28);
    final scroll = find.ancestor(
      of: measurement,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.left,
      ),
    );
    expect(t.state<ScrollableState>(scroll).position.maxScrollExtent,
        greaterThan(0));

    await t.tap(find.text('Show tips'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 220));
    final frame = find.byKey(const ValueKey('fraction-calculator-frame'));
    final tips = find.byType(CollapsibleTipsBar);
    final panel = find.descendant(
      of: tips,
      matching: find.byType(SingleChildScrollView),
    );
    expect(t.getRect(frame).bottom, lessThanOrEqualTo(568 - 34));
    expect(t.getRect(tips).bottom, lessThan(t.getRect(frame).bottom));
    expect(t.getSize(panel).height, lessThanOrEqualTo(112));
    await t.drag(panel, const Offset(0, -90));
    await t.pump();
    final tipsScroll =
        find.descendant(of: panel, matching: find.byType(Scrollable));
    expect(
        t.state<ScrollableState>(tipsScroll).position.pixels, greaterThan(0));
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'fraction calculator accepts decimals, fractions, and percentages',
      (t) async {
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(const MaterialApp(home: FeetInchFractionCalculator()));

    Future<void> press(List<String> keys) async {
      for (final key in keys) {
        final button = find.text(key);
        await t.ensureVisible(button);
        await t.tap(button);
        await t.pump();
      }
    }

    expect(find.text('13'), findsNothing);
    expect(find.text('14'), findsNothing);
    await press(['1', '.', '.', '2', '+', '1/8', '✓']);
    expect(find.text('1.325"'), findsOneWidget);

    await press(['Feet', '1', '.', '1', '✓']);
    expect(find.text('1\' 1.2"'), findsOneWidget);
    await press(['2', '.', '7', '5', '✓']);
    expect(find.text('2\' 9"'), findsOneWidget);

    await press(['Inches', '12', '+', '10', '%', '✓']);
    expect(find.text('13.2"'), findsOneWidget);
    await press(['12', '×', '10', '%', '✓']);
    expect(find.text('1.2"'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  for (final size in [const Size(390, 844), const Size(360, 800)]) {
    testWidgets('fraction tips stay inside frame and safe area at $size',
        (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPadding);
      await t.pumpWidget(const MaterialApp(home: FeetInchFractionCalculator()));
      await t.pump();
      final frame = find.byKey(const ValueKey('fraction-calculator-frame'));
      final tips = find.byType(CollapsibleTipsBar);
      expect(t.widget<CollapsibleTipsBar>(tips).topMargin, 0);
      void checkBorders() {
        final rect = t.getRect(frame);
        expect(rect.bottom, lessThanOrEqualTo(size.height - 34));
        expect(t.getRect(tips).bottom, lessThan(rect.bottom));
      }

      checkBorders();
      expect(t.widget<CollapsibleTipsBar>(tips).text,
          startsWith('1. Choose Feet or Inches'));
      await t.tap(find.text('Show tips'));
      await t.pump();
      checkBorders();
      expect(find.textContaining('Each tenth of a foot is 1.2 inches'),
          findsOneWidget);
      expect(
          find.textContaining('Long-press ✓ after an answer'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('pipe and box fit without unnecessary scrolling at $size',
        (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPadding);
      await t.pumpWidget(const MaterialApp(home: PipeAndBoxFill()));
      await t.pump(const Duration(milliseconds: 500));
      final scroll = find.descendant(
          of: find.byKey(const ValueKey('pipe-box-visuals-scroll')),
          matching: find.byType(Scrollable));
      final position = t.state<ScrollableState>(scroll).position;
      expect(position.maxScrollExtent, closeTo(0, .01));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 10));
    });
  }
}

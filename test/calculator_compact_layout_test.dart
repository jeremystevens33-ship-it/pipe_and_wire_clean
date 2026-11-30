import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/feet_inch_fraction_calculator.dart';
import 'package:pipe_and_wire_clean/collapsible_tips_bar.dart';
import 'package:pipe_and_wire_clean/pipe_and_box_fill.dart';

void main() {
  for (final size in [const Size(390, 844), const Size(360, 800)]) {
    testWidgets('fraction tips stay inside frame and safe area at $size', (t) async {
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
      expect(find.textContaining('Long-press ✓ after an answer'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('pipe and box fit without unnecessary scrolling at $size', (t) async {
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

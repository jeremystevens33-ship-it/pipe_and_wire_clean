import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/collapsible_tips_bar.dart';
import 'package:pipe_and_wire_clean/pipe_and_box_fill.dart';

void main() {
  for (final profile in [
    (const Size(360, 640), 1.0),
    (const Size(390, 844), 1.0),
    (const Size(432, 960), 1.3),
  ]) {
    testWidgets('Pipe Dashboard adds on each tap and guides wire entry: $profile', (tester) async {
      tester.view.physicalSize = profile.$1;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final iphone = profile.$1.width == 390;
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(platform: iphone ? TargetPlatform.iOS : TargetPlatform.android),
        builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(profile.$2),
          padding: iphone ? const EdgeInsets.only(top: 47, bottom: 34) : null), child: child!),
        home: const PipeAndBoxFill()));
      Future<void> tick() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 800));
      }
      dynamic named(String type) => tester.widget(find.byWidgetPredicate((w) => w.runtimeType.toString() == type));
      dynamic dropdown(String hint) => tester.widget(find.byWidgetPredicate((w) =>
        w.runtimeType.toString() == '_StyledDropdown' && (w as dynamic).hint == hint));
      Finder hot = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_WireStepper' && (w as dynamic).label == 'H');
      Future<void> addHot() async {
        await tester.tap(find.descendant(of: hot, matching: find.byIcon(Icons.add)));
        await tick();
      }
      final pipe = find.byWidgetPredicate((w) => w is Hero && w.tag == 'pipe-hero');
      await tick();
      final ground = find.byWidgetPredicate((w) =>
          w.runtimeType.toString() == '_WireStepper' && (w as dynamic).label == 'G');
      final tipsBorder = find.descendant(of: find.byType(CollapsibleTipsBar),
          matching: find.byType(DecoratedBox)).first;
      final tipsBounds = tester.getRect(tipsBorder);
      expect(tipsBounds.left, closeTo(tester.getRect(hot).left, .01));
      expect(tipsBounds.right, closeTo(tester.getRect(ground).right, .01));
      expect(tipsBounds.top - tester.getRect(hot).bottom, closeTo(6, .01));
      final stepperBounds = tester.getRect(hot);
      await tester.tap(find.byTooltip('Show tips'));
      await tick();
      expect(find.textContaining('Follow the red buttons'), findsOneWidget);
      expect(find.text('Select Pipe Size'), findsOneWidget);
      expect(tester.getRect(tipsBorder).top, lessThan(tipsBounds.top));
      expect(tester.getRect(tipsBorder).bottom, tipsBounds.bottom);
      expect(tester.getRect(hot), stepperBounds);
      await tester.tap(find.byTooltip('Hide tips'));
      await tick();
      expect(tester.getRect(tipsBorder), tipsBounds);
      await tester.tap(find.text('Pipe Size'));
      await tick();
      named('_PipeSelectionGrid').onSelect('1', PipeType.rmc);
      await tick();
      dropdown('Box Size').onChanged('8x8x4');
      await tick();
      await tester.tap(find.text('Wire Size'));
      await tick();
      named('_WireSelectionGrid').onSelect('12 AWG', ConductorMaterial.copper);
      await tick();
      dropdown('Insulation').onChanged('THHN');
      await tick();
      await addHot();
      final pipeCenter = tester.getCenter(pipe);
      expect(tester.getCenter(find.byKey(const ValueKey('main-pipe-add'))).dy, closeTo(pipeCenter.dy, 1));
      expect(tester.getCenter(find.byKey(const ValueKey('main-pipe-remove'))).dy, closeTo(pipeCenter.dy, 1));
      expect(tester.widget<Text>(find.text('VOLTAGE DROP')).style!.fontSize,
        tester.widget<Text>(find.text('DERATING')).style!.fontSize);
      await tester.tap(find.byKey(const ValueKey('main-pipe-add')));
      await tick();
      expect(find.text('Pipe Dashboard'), findsNothing);
      expect(find.byTooltip('Show tips'), findsOneWidget);
      expect(find.textContaining('Pipe 2 is ready.'), findsOneWidget);
      await tester.tap(find.byTooltip('Show tips')); await tick();
      expect(find.textContaining('1" RMC feeds'), findsOneWidget);
      expect(find.textContaining('Pipe 2 is ready'), findsOneWidget);
      await tester.tap(find.byTooltip('Hide tips')); await tick();
      await tester.tap(find.byKey(const ValueKey('main-pipe-remove')));
      await tick();
      // The empty new pipe can be removed without losing the original wires.
      if (iphone) {
        final neutral = find.byWidgetPredicate((w) =>
            w.runtimeType.toString() == '_WireStepper' && (w as dynamic).label == 'N');
        await tester.tap(find.descendant(of: neutral, matching: find.byIcon(Icons.add)));
        await tick();
      }
      await tester.tap(pipe);
      await tick();
      expect(find.text('Pipe Dashboard'), findsOneWidget);
      final fill = find.byKey(const ValueKey('pipe-dashboard-fill-percent'));
      final ring = tester.getRect(find.ancestor(
        of: fill, matching: find.byType(PulsingGlowBorder)));
      if (profile.$1.width < 432) {
        expect(find.ancestor(of: fill, matching: find.byType(Scrollable)),
          findsNothing);
        final controls = find.byKey(const ValueKey('pipe-dashboard-controls'));
        expect(tester.getCenter(controls), ring.center);
        final percent = tester.getRect(fill);
        expect((percent.bottomRight - ring.center).distance,
          lessThan(ring.width / 2 - 10), reason: '$percent inside $ring');
        if (iphone) {
          expect(find.descendant(of: controls, matching: find.byType(PageView)),
            findsOneWidget);
        }
      }
      for (var count = 2; count <= 11; count++) {
        final add = find.byKey(const ValueKey('pipe-dashboard-add'));
        final topRow = find.ancestor(of: add, matching: find.byType(Row)).first;
        final topBounds = tester.getRect(topRow);
        // Preserve the selector width and inset matched to the June phone reference.
        if (profile.$1.width >= 432) {
          expect(topBounds.width, closeTo(220, 1));
          expect(topBounds.top, closeTo(66 + profile.$1.height * .25, 1));
        }
        expect(topBounds.center.dx, closeTo(profile.$1.width / 2, 1));
        final fillRow = find.ancestor(of: find.text('Conduit Fill'), matching: find.byType(Row)).first;
        final fillBounds = tester.getRect(fillRow);
        expect(fillBounds.center.dx, closeTo(profile.$1.width / 2, 1));
        expect(fillBounds.width, lessThanOrEqualTo(profile.$1.width - 48));
        // A tap below the visible circle must also add exactly one pipe.
        final center = tester.getCenter(add);
        await tester.tapAt(center + (count > 6 ? const Offset(7, 7) : Offset.zero));
        await tick();
        final dynamic dashboard = named('_PipeUIDetailView');
        expect(dashboard.pipes.length, count);
        expect(dashboard.activePipeIndex, count - 1);
        expect(dashboard.pipes.last.pipeType, PipeType.rmc);
      }
      await tester.tapAt(tester.getCenter(find.byKey(const ValueKey('pipe-dashboard-remove'))));
      await tick();
      expect(named('_PipeUIDetailView').pipes.length, 10);
      await tester.tapAt(tester.getCenter(find.byKey(const ValueKey('pipe-dashboard-add'))));
      await tick();
      expect(named('_PipeUIDetailView').pipes.length, 11);
      expect(find.text('Add wires on main dashboard'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('pipe-dashboard-return')));
      await tick();
      expect(find.byTooltip('Show tips'), findsOneWidget);
      await tester.tap(find.byTooltip('Show tips'));
      await tick();
      final tips = find.textContaining('RMC feeds');
      expect(tips, findsOneWidget);
      expect(tester.widget<Text>(tips).data, contains('8x8x4'));
      expect(tester.widget<Text>(tips).data, contains('Change Wire Size'));
      expect(tester.widget<Text>(tips).data, contains('review its wire sizes'));
      await tester.tap(find.byTooltip('Hide tips'));
      await tick();
      await tester.tap(find.text('12 AWG CU'));
      await tick();
      named('_WireSelectionGrid').onSelect('14 AWG', ConductorMaterial.copper);
      await tick();
      await addHot();
      await tester.tap(pipe);
      await tick();
      final dynamic dashboard = named('_PipeUIDetailView');
      expect(dashboard.pipes.length, 11);
      expect(dashboard.pipes.first.wires.first.size, '12 AWG');
      expect(dashboard.pipes.last.wires.single.size, '14 AWG');
      expect(find.text('Back to main dashboard'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('pipe-dashboard-return')));
      await tick();
      await tester.tap(find.byKey(const ValueKey('main-pipe-remove')));
      await tick();
      expect(find.text('Remove Pipe 11?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tick();
      await tester.tap(find.byKey(const ValueKey('main-pipe-remove')));
      await tick();
      await tester.tap(find.text('Remove pipe'));
      await tick();
      await tester.tap(pipe);
      await tick();
      expect(named('_PipeUIDetailView').pipes.length, 10);
      expect(named('_PipeUIDetailView').pipes.first.wires.first.size, '12 AWG');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    });
  }
}

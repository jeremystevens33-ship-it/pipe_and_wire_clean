import 'package:pipe_and_wire_clean/bending_data.dart' as bend;
import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/kick_90.dart';
import 'package:pipe_and_wire_clean/keypad_5.dart' show NumericInputKeypad;
import 'package:pipe_and_wire_clean/kick_angle_preview.dart';
import 'package:pipe_and_wire_clean/triangle_calculator.dart' show TriangleDiagram, RulerPad;
import 'dart:math' as math;

void main() {
  for (final spec in [
    (const Size(390, 844), 1.0),
    (const Size(320, 568), 1.3),
    (const Size(820, 1180), 1.0),
    (const Size(1032, 1376), 1.0),
    (const Size(1024, 1366), 1.0),
  ]) {
    testWidgets(
        'Kick angle preview/cancel/apply preserves other inputs ${spec.$1}',
        (t) async {
      SharedPreferences.setMockInitialValues({});
      t.view.physicalSize = spec.$1;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(MaterialApp(
          builder: (c, child) => MediaQuery(
              data: MediaQuery.of(c)
                  .copyWith(textScaler: TextScaler.linear(spec.$2)),
              child: RepaintBoundary(
                key: const ValueKey('kick-review-image'),
                child: child!,
              )),
          home: const Kick90Screen()));
      Future<void> capture(String name) async {
        if (spec.$1.width != 390) return;
        await t.runAsync(() async {
        final boundary = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('kick-review-image')));
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('build/kick_preview_qa/$name.png');
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
        });
      }
      Future<void> tap(Finder finder) async {
        await t.ensureVisible(finder);
        await t.pump();
        await t.tap(finder);
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
      }

      await tap(find.text('Select Pipe Size').last);
      await tap(find.text('3/4"').last);
      await tap(find.text('Select Bender Brand').last);
      await tap(find.byKey(const ValueKey('bender-vendor-Ideal')));
      await tap(find.byKey(const ValueKey('bender-material-Ideal')));
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 200));
      final diameter = find.ancestor(
        of: find.text('3/4"'), matching: find.byType(Container)).first;
      final bender = find.byKey(const ValueKey('current-bender-setup'));
      final takeUp = find.ancestor(
        of: find.text('Take Up'), matching: find.byType(Row)).first;
      final gap = t.getTopLeft(bender).dy - t.getBottomLeft(diameter).dy;
      if (spec.$1.shortestSide < 600) {
        expect(gap, closeTo(6, .01));
      } else {
        expect(gap, greaterThanOrEqualTo(6));
      }
      expect(t.getTopLeft(takeUp).dy - t.getBottomLeft(bender).dy, closeTo(gap, .01));

      final dynamic state = t.state(find.byType(Kick90Screen));
      state.stubCtrl.text = '12';
      state.kickCtrl.text = '3';
      state.angleCtrl.text = '45';
      state.legCtrl.text = '65';
      await tap(find.text('Done'));
      final angleRow = find.ancestor(
        of: find.text('Kick Angle'), matching: find.byType(Row)).first;
      final angleField = find.descendant(
        of: angleRow, matching: find.byType(GestureDetector));
      await tap(angleField.first);
      final keypad = find.byType(NumericInputKeypad);
      Finder key(String label) =>
          find.descendant(of: keypad, matching: find.text(label));
      for (final labels in [
        ['10°', '0', '15°'],
        ['22.5°', '30°', '45°'],
      ]) {
        final centers = labels.map((label) => t.getCenter(key(label))).toList();
        expect(centers[0].dy, centers[1].dy);
        expect(centers[1].dy, centers[2].dy);
        expect(centers[0].dx, lessThan(centers[1].dx));
        expect(centers[1].dx, lessThan(centers[2].dx));
      }
      expect(t.getCenter(key('22.5°')).dy, greaterThan(t.getCenter(key('10°')).dy));
      expect(key('60°'), findsNothing);
      await tap(key('6'));
      await tap(key('0'));
      expect(state.angleCtrl.text, '60');
      await tap(find.descendant(of: keypad, matching: find.byIcon(Icons.check_circle)));
      expect(state.angleCtrl.text, '60');
      await tap(angleField.first);
      await tap(key('15°'));
      expect(state.angleCtrl.text, '15°');
      state.angleCtrl.text = '45';
      state.legCtrl.text = '65';
      await t.pump();

      await tap(find.byKey(const ValueKey('kick-view-triangle')));
      expect(t.widget<TriangleDiagram>(find.byType(TriangleDiagram)).oppValue, '3"');
      await tap(find.byKey(const ValueKey('triangle-field-adj')));
      await tap(find.byKey(const ValueKey('triangle-field-opp')));
      await tap(find.descendant(of: find.byType(RulerPad), matching: find.text('6')));
      await tap(find.text('✓'));
      await tap(find.text('Apply to Kick 90'));
      expect(find.text('Run  6"'), findsOneWidget);
      expect(find.textContaining('Mark B  '), findsNothing);
      await tap(find.byKey(const ValueKey('kick-triangle-confirm')));
      expect(find.text('View Triangle · Run 6"'), findsOneWidget);
      expect(state.kickCtrl.text, '3');
      expect(state.markBOut, isEmpty);
      state.angleCtrl.text = '45';
      await t.pump();

      await tap(find.text('Continue'));
      final notch = find.ancestor(
        of: find.text('USE NOTCH'), matching: find.byType(Container)).first;
      final decor = t.widget<Container>(notch).decoration as BoxDecoration;
      expect((decor.gradient as LinearGradient).colors.first, const Color(0xFF8A1010));

      state.calculate();
      await t.pump();
      final before = [state.markAOut, state.markBOut, state.markCOut];
      await tap(find.text('Check bender fit before bending'));
      await tap(find.byKey(const ValueKey('kick-angle-toggle')));
      for (final angle in [30.0, 45.0, 60.0]) {
        expect(
            t
                .widget<ChoiceChip>(find.byKey(ValueKey('kick-angle-$angle')))
                .onSelected,
            isNull);
      }
      for (final angle in [10.0, 15.0, 22.5]) {
        expect(
            t
                .widget<ChoiceChip>(find.byKey(ValueKey('kick-angle-$angle')))
                .onSelected,
            isNotNull);
      }
      await tap(find.byKey(const ValueKey('kick-angle-15.0')));
      expect(find.textContaining('End of 90 to start of kick:'), findsOneWidget);
      expect(find.byKey(const ValueKey('kick-angle-toggle')), findsOneWidget);
      await capture('angle-buttons');
      expect([state.markAOut, state.markBOut, state.markCOut], before);
      expect(state.angleCtrl.text, '45');
      await tap(find.byKey(const ValueKey('kick-angle-cancel')));
      expect(find.byKey(const ValueKey('kick-angle-preview')), findsNothing);
      expect([state.markAOut, state.markBOut, state.markCOut], before);
      await tap(find.byKey(const ValueKey('kick-angle-toggle')));
      await tap(find.byKey(const ValueKey('kick-angle-22.5')));
      final preview = t.widget<KickAnglePreview>(find.byType(KickAnglePreview));
      final expected = preview.options.singleWhere((o) => o.angle == 22.5);
      await tap(find.byKey(const ValueKey('kick-angle-apply')));
      expect(state.angleCtrl.text, '22.5°');
      expect(state.stubCtrl.text, '12');
      expect(state.kickCtrl.text, '3');
      expect(state.legCtrl.text, '65');
      expect(state.markAOut, before[0]);
      expect(state.markBOut, state.fmtInches(expected.markB));
      expect(state.markCOut, state.fmtInches(expected.cutLength));
      expect(find.byKey(const ValueKey('kick-angle-preview')), findsNothing);
      await tap(find.byKey(const ValueKey('kick-result-measuring-end')));
      final pipeRect = t.getRect(find.byKey(const ValueKey('kick-result-straight-pipe')));
      final labelRect = t.getRect(find.byKey(const ValueKey('kick-result-measuring-end')));
      expect(labelRect.top - pipeRect.bottom, greaterThanOrEqualTo(4));
      if (spec.$1.shortestSide >= 600) {
        final diagram = t.getRect(find.byWidgetPredicate((w) =>
            w is Image && w.image is AssetImage &&
            (w.image as AssetImage).assetName == 'assets/images/bends/kick_90.png'));
        final screen = spec.$1;
        final actions = t.getRect(find.text('Parallel').last);
        expect(actions.top, greaterThan(labelRect.bottom));
        expect(actions.bottom, lessThan(screen.height));
        expect(pipeRect.left, greaterThan(0));
        expect(pipeRect.right, lessThan(screen.width));
        expect(diagram.bottom, lessThan(pipeRect.top));
        expect(pipeRect.center.dx, closeTo(screen.width / 2, 1));
        expect(pipeRect.width, inInclusiveRange(screen.width * .8, screen.width * .94));
        expect(diagram.width, greaterThan(screen.width * .8));
      }
      await capture('result-spacing');

      state.kickCtrl.text = '7 1/2';
      state.angleCtrl.text = '15';
      state.calculate();
      await t.pump();
      final startingMark = state.markBOut;
      final triangleButton = find.byKey(const ValueKey('kick-view-triangle'));
      final diagram = find.byType(TriangleDiagram);
      final applyTriangle = find.text('Apply to Kick 90');
      Future<void> openTriangle() async {
        await tap(triangleButton);
        expect(find.text('Kick Triangle'), findsOneWidget);
        final guide = find.textContaining('Hyp = distance between bends');
        final details = find.textContaining('A shorter run makes the kick steeper');
        await tap(guide);
        expect(details.hitTestable(), findsOneWidget);
        await t.pump(const Duration(milliseconds: 250));
        await tap(guide);
        expect(details.hitTestable(), findsNothing);
        expect(t.getTopLeft(guide).dy, greaterThan(t.getBottomLeft(diagram).dy));
        final seed = t.widget<TriangleDiagram>(diagram);
        expect(seed.oppValue, '7 1/2"');
        expect(seed.angleValue, '15°');
        expect(seed.adjValue, '28"');
        expect(seed.hypValue, '29"');
      }
      Future<void> setRun() async {
        await tap(find.byKey(const ValueKey('triangle-field-adj')));
        expect(applyTriangle, findsNothing);
        await tap(find.byKey(const ValueKey('triangle-field-opp')));
        for (final digit in ['2', '0']) {
          await tap(find.descendant(
            of: find.byType(RulerPad), matching: find.text(digit),
          ));
        }
        await tap(find.text('✓'));
        final edited = t.widget<TriangleDiagram>(diagram);
        expect(edited.oppValue, '7 1/2"');
        expect(edited.adjValue, '20"');
      }

      await openTriangle();
      await capture('kick-triangle');
      await tap(find.byType(BackButton));
      expect(state.angleCtrl.text, '15');
      expect(state.markBOut, startingMark);

      await openTriangle();
      await setRun();
      await tap(applyTriangle);
      expect(find.text('Review Kick Triangle'), findsOneWidget);
      expect(find.text('Kick angle  20.6°'), findsOneWidget);
      expect(find.textContaining('Mark B  '), findsOneWidget);
      await capture('kick-triangle-review');
      await tap(find.text('Cancel'));
      expect(state.angleCtrl.text, '15');
      expect(state.markBOut, startingMark);

      await openTriangle();
      await setRun();
      await tap(applyTriangle);
      final markPreview = t.widget<Text>(find.textContaining('Mark B  ')).data!;
      final cutPreview = t.widget<Text>(find.textContaining('Cut length  ')).data!;
      await tap(find.byKey(const ValueKey('kick-triangle-confirm')));
      const appliedAngle = 20.6;
      expect(state.angleCtrl.text, '$appliedAngle°');
      final expectedRun = state.fmtInches(7.5 / math.tan(appliedAngle * math.pi / 180));

      expect(state.kickCtrl.text, '7 1/2');
      expect(state.stubCtrl.text, '12');
      expect(state.legCtrl.text, '65');
      final od = bend.emtOD['0.75']!;
      const clr = 5.203125;
      final centerline = 12 - bend.calculateGain90(clr, od) +
          7.5 / math.sin(appliedAngle * math.pi / 180) + od / 2;
      final notchMark = bend.convertCenterMarkTo45NotchMark(
        centerMark: centerline, clr: clr, angleDeg: appliedAngle,
      );
      expect(state.markBOut, state.fmtInches(notchMark));
      expect(state.markBOut, isNot(state.fmtInches(centerline)));
      expect(markPreview, 'Mark B  ${state.markBOut}');
      expect(cutPreview, 'Cut length  ${state.markCOut}');
      expect(state.markAOut, '6"');
      expect(state.markBOut, isNot(startingMark));
      expect(find.text('View Triangle · Run $expectedRun'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}

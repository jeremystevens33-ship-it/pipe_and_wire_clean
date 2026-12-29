import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;
import 'package:pipe_and_wire_clean/remembered_bender_setup.dart';
import 'package:pipe_and_wire_clean/saddle_bend_screen.dart';
import 'package:pipe_and_wire_clean/rack_state.dart';

void main() {
  for (final points in [3, 4]) {
    testWidgets('Rigid $points-point saddle reuses saved end allowances', (tester) async {
      SharedPreferences.setMockInitialValues({
        'last_bending_setup_v1': '{"brand":"Greenlee 1818","size":"1.0","type":"rigid"}',
        'rigid_offset_allowances_v1_1.0': ['+3/4|-3/8'],
      });
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: SaddleBendScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      Future<void> tap(String text) async {
        final finder = find.text(text).last;
        await tester.ensureVisible(finder);
        await tester.pump();
        await tester.tap(finder);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));
      }
      await tap('Use Previous');
      await tap('Done');
      await tap('$points-POINT');
      final dynamic state = tester.state(find.byType(SaddleBendScreen));
      state.measurement1Ctrl.text = points == 3 ? '36' : '68';
      state.measurement2Ctrl.text = '4';
      state.measurement3Ctrl.text = '22.5';
      state.measurement4Ctrl.text = points == 3 ? '45' : '12';
      state.measurement5Ctrl.text = '100';
      await tester.pump();
      state.calculate();
      await tester.pump();
      List<double> marks() => [state.markAOut, state.markBOut, state.markCOut,
        if (points == 4) state.markDOut, state.cutLengthOut]
        .map((mark) => RackState.parseInches(mark as String)).toList();
      final base = marks();
      await tester.scrollUntilVisible(find.text('Rigid cut length adjustments'), 150, scrollable: find.byType(Scrollable).first);
      await tap('Rigid cut length adjustments');
      expect(tester.getCenter(find.text('START')).dx,
          greaterThan(tester.getCenter(find.text('END')).dx));
      await tap('Use saved allowances');
      await tap('Start +3/4″ / End -3/8″');
      await tap('Apply');
      final adjusted = [...base.take(points).map((mark) => mark + .75), base.last + .375];
      expect(marks(), adjusted);
      state.calculate();
      await tester.pump();
      expect(marks(), adjusted);
      await tap('Rigid allowances applied · Edit');
      await tap('Clear');
      expect(marks(), base);
      state.measurement5Ctrl.clear();
      state.calculate();
      await tester.pump();
      expect(find.text('Rigid cut length adjustments'), findsNothing);
      expect(state.cutLengthOut, '');
    });
  }
  test('field four-bend example reproduces the displayed marks without changing radius math', () {
    b.Saddle4PointResult result(double length, {double distance = 37.5, double width = 30.5}) => b.calculateSaddle4Point(
      distToCenter: distance, height: 3.5, angleDeg: 30, obstructionLength: width,
      pipeOD: .922, clr: 6.3125, deduct: 6, runLength: length,
      method: b.BendingMethod.centerline);
    final forward = result(120);
    final actual = [forward.markA, forward.markB, forward.markC, forward.markD];
    expect(actual.map((mark) => (mark * 16).round() / 16), [14.5625, 21.5625, 55.3125, 62.3125]);
    expect(forward.markB - forward.markA, closeTo(7, 1e-9));
    expect(forward.markC - forward.markB, closeTo(30.5 + 6.3125 * math.pi / 6, 1e-9));
    final reversed = result(60);
    expect([reversed.markD, reversed.markC, reversed.markB, reversed.markA], actual);
    final revised = result(115.5, distance: 70, width: 16);
    expect([revised.markA, revised.markB, revised.markC, revised.markD]
      .map((mark) => (mark * 16).round() / 16), [87.5625, 80.5625, 61.3125, 54.3125]);
    expect((revised.cutLength * 16).round() / 16, 117.375);
  });

  for (final distance in [37.5, 84.0]) {
    testWidgets('four-bend labels follow right-hand origin at $distance', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(430, 950);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final model = b.matchingBenderModels(brand: b.greenlee555ClassicBrand,
        conduitSize: distance == 84 ? '2.0' : '0.75',
        conduitType: b.ConduitType.emt).single;
      await tester.runAsync(() => RememberedBenderSetup.remember(model));
      await tester.pumpWidget(const MaterialApp(home: SaddleBendScreen()));
      await tester.pump(); await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(() => RememberedBenderSetup.load()); await tester.pump();
      await tester.tap(find.text('Use Previous'));
      await tester.pump();
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done')); await tester.pump();
      await tester.tap(find.text('4-POINT')); await tester.pump();
      final dynamic state = tester.state(find.byType(SaddleBendScreen));
      state.radiusCtrl.text = '6 5/16';
      state.takeUpCtrl.text = '6';
      state.measurement1Ctrl.text = '$distance';
      state.measurement2Ctrl.text = '3 1/2';
      state.measurement3Ctrl.text = '30';
      state.measurement4Ctrl.text = '30 1/2';
      state.measurement5Ctrl.text = '';
      await tester.pump();
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue')); await tester.pump();
      await tester.ensureVisible(find.text('USE CENTERLINE'));
      await tester.tap(find.text('USE CENTERLINE')); await tester.pump();
      state.calculate(); await tester.pump();
      expect(state.cutLengthOut, isEmpty);
      if (distance == 37.5) {
        expect(state.markAOut, state.fmtInches(14.5625));
        expect(state.markBOut, state.fmtInches(21.5625));
        expect(state.markCOut, state.fmtInches(55.3125));
        expect(state.markDOut, state.fmtInches(62.3125));
      }
      final a = find.byKey(const ValueKey('saddle-mark-A'));
      final cut = find.byKey(const ValueKey('saddle-mark-CUT'));
      await tester.scrollUntilVisible(a, 250, scrollable: find.byType(Scrollable).first);
      expect(cut, findsNothing);
      final order = distance < 60 ? ['D', 'C', 'B', 'A'] : ['A', 'B', 'C', 'D'];
      final xs = [for (final label in order)
        tester.getCenter(find.byKey(ValueKey('saddle-mark-$label'))).dx];
      for (var i = 1; i < xs.length; i++) expect(xs[i], greaterThan(xs[i - 1]));
      expect(tester.getRect(find.byKey(const ValueKey('saddle-measuring-end'))).right, greaterThan(xs.last));
      await tester.tap(find.text('Show tips'));
      await tester.pump();
      expect(find.textContaining('calibrated 30° center-of-bend reference'), findsOneWidget);
      expect(find.textContaining('Use the Notch for all bends'), findsNothing);
      if (distance == 84) {
        await tester.tap(find.text('Hide tips'));
        await tester.pump(const Duration(milliseconds: 300));
        final notice = find.text('Check bender fit before bending');
        await tester.ensureVisible(notice);
        await tester.tap(notice);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        final review = find.text('Review measurements');
        await tester.ensureVisible(review);
        await tester.tap(review);
        await tester.pump();
        state.radiusCtrl.text = '9 1/4';
        state.takeUpCtrl.text = '15 3/8';
        state.measurement1Ctrl.text = '75';
        state.measurement2Ctrl.text = '8';
        state.measurement3Ctrl.text = '22.5';
        state.measurement4Ctrl.text = '24';
        state.measurement5Ctrl.text = '108';
        await tester.pump();
        await tester.ensureVisible(find.text('Continue'));
        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.ensureVisible(find.text('USE HOOK'));
        await tester.tap(find.text('USE HOOK'));
        state.calculate();
        await tester.pump();
        expect(state.markAOut, '104 1/2"');
        expect(state.markDOut, '35"');
        expect(state.cutLengthOut, '111 3/16"');
        await tester.ensureVisible(notice);
        await tester.tap(notice);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.textContaining('1 15/16" past the far end'), findsOneWidget);
        final angles = find.text('Try another angle');
        await Scrollable.ensureVisible(tester.element(angles), alignment: .35);
        await tester.pump();
        await tester.tap(angles);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.textContaining('No listed angle clears'), findsOneWidget);
        expect(find.textContaining('manufacturer minimum 10"'), findsOneWidget);

        state.measurement1Ctrl.text = '70';
        state.measurement4Ctrl.text = '16';
        state.measurement5Ctrl.text = '108 1/2';
        state.calculate();
        await tester.pump();
        expect(state.markAOut, '95 1/2"');
        expect(state.markDOut, '34"');
        expect(state.cutLengthOut, '111 11/16"');
        expect(notice, findsNothing);
        expect(find.text('Overall Cut Length'), findsOneWidget);
        expect(tester.getRect(cut).right, lessThan(tester.getRect(a).left));
        await tester.tap(find.text('Show tips'));
        await tester.pump();
        expect(find.textContaining('hook facing away from the end'), findsOneWidget);
        expect(find.textContaining('supported horizontal position'), findsOneWidget);

        await tester.tap(find.text('Hide tips'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        state.measurement3Ctrl.text = '30';
        state.calculate();
        await tester.pump();
        await tester.ensureVisible(notice);
        await tester.tap(notice);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await Scrollable.ensureVisible(tester.element(angles), alignment: .35);
        await tester.pump();
        await tester.tap(angles);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.textContaining('Amber angles fit the pipe layout'), findsOneWidget);
        final useAngle = find.widgetWithText(OutlinedButton, '22.5°');
        await tester.ensureVisible(useAngle);
        await tester.tap(useAngle);
        await tester.pump();
        expect(state.measurement3Ctrl.text, '22.5°');
        expect(state.markAOut, '95 1/2"');
        expect(notice, findsNothing);

        await tester.tap(find.byIcon(Icons.info_outline));
        await tester.pump();
        expect(find.text('Four-Bend Saddle Help'), findsOneWidget);
        expect(find.text('Push-Through Method'), findsOneWidget);
        expect(find.textContaining('For a three-bend saddle'), findsNothing);
        expect(find.text('Use Hook'), findsOneWidget);
        expect(find.text('Use Centerline'), findsOneWidget);
        expect(find.text('Use Notch'), findsNothing);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }

  for (final method in b.BendingMethod.values) {
    for (final distance in [24.0, 60.0, 84.0]) {
      test('${method.name} $distance: A farthest, B middle, C closest, same physical marks', () {
        const height = 6.0, angle = 30.0, od = 1.163, radius = 5.0, deduct = 8.0;
        final result = b.calculateSaddle3Point(centerDistance: distance, height: height,
          angleDeg: angle, pipeOD: od, clr: radius, deduct: deduct,
          runLength: 120, method: method);
        final middle = distance + height * math.tan(math.pi / 12);
        final gap = height / math.sin(math.pi / 6) + od;
        final reverse = distance > 60;
        double reference(double center, double bendAngle) => b.convertCenterMarkToBenderReference(
          centerMark: center, method: method, clr: radius, deduct: deduct,
          pipeOD: od, angleDeg: bendAngle, reverse: reverse);
        expect(result.markA, greaterThan(result.markB));
        expect(result.markB, greaterThan(result.markC));
        expect(result.markA, closeTo(reference(middle + gap, angle), 1e-9));
        expect(result.markB, closeTo(reference(middle, angle * 2), 1e-9));
        expect(result.markC, closeTo(reference(middle - gap, angle), 1e-9));
        expect(result.cutLength, closeTo(120 + 2 * height * math.tan(math.pi / 12), 1e-9));
      });
    }
  }

  for (final distance in [24, 84]) {
    testWidgets('three-bend result at $distance matches the right-hand measuring origin', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(430, 950);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final model = b.matchingBenderModels(
        brand: distance == 24 ? 'Ideal' : b.greenlee555ClassicBrand,
        conduitSize: '1.0', conduitType: b.ConduitType.emt).single;
      await tester.runAsync(() => RememberedBenderSetup.remember(model));
      await tester.pumpWidget(const MaterialApp(home: SaddleBendScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(() => RememberedBenderSetup.load());
      await tester.pump();
      await tester.tap(find.text('Use Previous'));
      await tester.pump();
      final proceed = find.text('Done');
      await tester.ensureVisible(proceed);
      await tester.tap(proceed);
      await tester.pump();
      await tester.tap(find.text('3-POINT'));
      await tester.pump();
      final dynamic state = tester.state(find.byType(SaddleBendScreen));
      state.measurement1Ctrl.text = '$distance';
      state.measurement2Ctrl.text = '6';
      state.measurement3Ctrl.text = '30';
      state.measurement4Ctrl.text = '60';
      state.measurement5Ctrl.text = '120';
      await tester.pump();
      state.calculate();
      await tester.pump();
      expect(find.text('Mark A (Farthest)'), findsOneWidget);
      expect(find.text('Mark B (Middle)'), findsOneWidget);
      expect(find.text('Mark C (Closest)'), findsOneWidget);
      final expected = b.calculateSaddle3Point(centerDistance: distance.toDouble(), height: 6,
        angleDeg: 30, pipeOD: b.emtOD['1.0']!, clr: model.clr, deduct: model.deduct,
        runLength: 120, method: distance == 24 ? b.BendingMethod.notch : b.BendingMethod.hook);
      expect(state.markAOut, state.fmtInches(expected.markA));
      expect(state.markBOut, state.fmtInches(expected.markB));
      expect(state.markCOut, state.fmtInches(expected.markC));
      final a = find.byKey(const ValueKey('saddle-mark-A'));
      await tester.scrollUntilVisible(a, 250, scrollable: find.byType(Scrollable).first);
      final xA = tester.getCenter(a).dx;
      final xB = tester.getCenter(find.byKey(const ValueKey('saddle-mark-B'))).dx;
      final xC = tester.getCenter(find.byKey(const ValueKey('saddle-mark-C'))).dx;
      final d = find.byKey(const ValueKey('saddle-mark-D'));
      expect(find.text('Mark D (Cut Length)'), findsOneWidget);
      expect(tester.getRect(d).right, lessThan(tester.getRect(a).left));
      expect(xA, lessThan(xB));
      expect(xB, lessThan(xC));
      expect(tester.getRect(find.byKey(const ValueKey('saddle-measuring-end'))).right, greaterThan(xC));
      expect(find.textContaining('Mark A (Nearest)'), findsNothing);
      if (distance == 84) {
        state.measurement1Ctrl.text = '85';
        state.measurement3Ctrl.text = '15';
        state.measurement4Ctrl.text = '30';
        state.measurement5Ctrl.text = '118';
        state.calculate();
        await tester.pump();
        expect(state.cutLengthOut, '119 9/16"');
        expect(find.text('Includes 1 9/16" shrink'), findsOneWidget);
        expect(find.text('Center to Outside Bend'), findsOneWidget);

        state.measurement5Ctrl.text = '118 1/2';
        state.calculate();
        await tester.pump();
        expect(state.cutLengthOut, '120 1/16"');
        final notice = find.text('Check bender fit before bending');
        await tester.ensureVisible(notice);
        await tester.tap(notice);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.textContaining('shorten the finished run'), findsOneWidget);
        final angles = find.text('Try another angle');
        await Scrollable.ensureVisible(tester.element(angles), alignment: .35);
        await tester.pump();
        await tester.tap(angles);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        final useAngle = find.widgetWithText(OutlinedButton, '22.5°');
        await tester.ensureVisible(useAngle);
        await tester.tap(useAngle);
        await tester.pump();
        expect(state.measurement4Ctrl.text, '22.5°');
        expect(state.measurement3Ctrl.text, '11.25°');
        expect(state.cutLengthOut, '119 11/16"');
      }
      state.measurement5Ctrl.clear();
      state.calculate();
      await tester.pump();
      expect(find.text('Mark D (Cut Length)'), findsNothing);
      expect(d, findsNothing);
      if (distance == 24) {
        await tester.tap(find.byIcon(Icons.info_outline));
        await tester.pump();
        expect(find.text('Three-Bend Saddle Help'), findsOneWidget);
        expect(find.text('Push-Through Method'), findsOneWidget);
        expect(find.textContaining('mark A, B, C, and D'), findsNothing);
        expect(find.text('Use Notch'), findsOneWidget);
        expect(find.text('Use Centerline'), findsOneWidget);
        expect(find.text('Use Hook'), findsNothing);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }
}

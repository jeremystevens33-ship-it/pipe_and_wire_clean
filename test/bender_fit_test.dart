import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;
import 'package:pipe_and_wire_clean/bender_fit.dart' as fit;
import 'package:pipe_and_wire_clean/bender_fit_notice.dart';
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/saved_bend_result.dart';
import 'package:pipe_and_wire_clean/kick_90.dart';
import 'package:pipe_and_wire_clean/back_to_back_90_2.dart';
import 'package:pipe_and_wire_clean/offset_starting_point_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Ideal 3/4 EMT reported overlap reproduces and requires a shallower angle than 30', () {
    final ideal = b.matchingBenderModels(brand: 'Ideal', conduitSize: '0.75',
        conduitType: b.ConduitType.emt).single;
    final od = b.emtOD['0.75']!;
    final gain = b.calculateGain90(ideal.clr, od);
    double center(double angle) => b.calculateKick90MarkB(stub: 12, kickHeight: 3,
        angleDeg: angle, gain90: gain, pipeOD: od, clr: ideal.clr,
        deduct: ideal.deduct, method: b.BendingMethod.centerline);
    double cut(double angle) => b.calculateKick90CutLength(stub: 12, leg: 65,
        kickHeight: 3, angleDeg: angle, gain90: gain);
    List<fit.BenderFitFinding> findings(double angle) => fit.checkKickBenderFit(
        bender: ideal, stub: 12, pipeOD: od, angle: angle,
        center: center(angle), pieceLength: cut(angle));
    expect(b.calculateKick90MarkA(stub: 12, takeUp: ideal.deduct), 6);
    expect((center(45) * 16).round() / 16, 13 + 9 / 16);
    expect((cut(45) * 16).round() / 16, 75 + 1 / 16);
    expect(findings(45).singleWhere((f) => f.code == 'curveOverlap').available,
        closeTo(-3, 1 / 16));
    expect(findings(30).any((f) => f.code == 'curveOverlap'), isTrue);
    expect(findings(22.5).any((f) => f.code == 'curveOverlap'), isFalse);
    // Clearing geometry does not establish the manufacturer's shoe/grip limit.
    expect(findings(22.5).any((f) => f.code == 'kickGripUnknown'), isTrue);
  });
  final fixture = jsonDecode(File('test/fixtures/greenlee_555_limits.json').readAsStringSync()) as Map;
  final sizes = List<String>.from(fixture['sizes']);
  final heights = fixture['offsetHeightByAngle'] as Map;
  for (final brand in [b.greenlee555ClassicBrand, b.greenlee555CxDxSingleBrand,
      b.greenlee555CxDxComboBrand]) {
    for (final type in [b.ConduitType.emt, b.ConduitType.rigid]) {
      for (var i = 0; i < sizes.length; i++) {
        final model = b.matchingBenderModels(brand: brand, conduitSize: sizes[i], conduitType: type).single;
        final od = (type == b.ConduitType.emt ? b.emtOD : b.grcOD)[sizes[i]]!;
        test('$brand ${type.name} ${sizes[i]} stub boundary', () {
          final minimum = model.deduct + (fixture['minimumStubBeyondDeduct'] as num);
          for (final delta in [-1 / 16, 0.0, 1 / 16]) {
            final issues = fit.check90BenderFit(bender: model, stub: minimum + delta,
                otherLeg: 60, pipeOD: od);
            expect(issues.any((v) => v.code == 'stubMinimum'), delta < 0);
            expect(issues.any((v) => v.code.endsWith('Unknown')), isFalse);
          }
        });
        test('$brand ${type.name} ${sizes[i]} offset boundaries', () {
          for (final entry in heights.entries) {
            final angle = double.parse(entry.key as String);
            final minimum = (entry.value[i] as num).toDouble();
            expect(fit.minimum555OffsetHeight(model, angle), minimum);
            for (final delta in [-1 / 16, 0.0, 1 / 16]) {
              final issues = fit.checkOffsetBenderFit(bender: model,
                  height: minimum + delta, angle: angle);
              expect(issues.any((v) => v.code == 'offsetMinimum'), delta < 0);
            }
          }
          for (final angle in [10.0, 22.5, 60.0]) {
            expect(fit.minimum555OffsetHeight(model, angle), isNull);
            expect(fit.checkOffsetBenderFit(bender: model, height: 24,
                angle: angle).single.code, 'offsetUnknown');
          }
        });
      }
    }
  }
  final model = b.matchingBenderModels(brand: b.greenlee555ClassicBrand,
      conduitSize: '2.0', conduitType: b.ConduitType.emt).single;
  const od = 2.197;
  test('Mark B 111 7/16 does not claim a full-stick kick is bendable', () {
    final issues = fit.checkKickBenderFit(bender: model, stub: 60,
      pipeOD: od, angle: 30, center: 111 + 7 / 16, pieceLength: 120);
    final grip = issues.singleWhere((v) => v.code == 'kickGripUnknown');
    expect(grip.available, closeTo(120 - 111.4375 - math.pi * model.clr / 12, 1e-9));
    expect(grip.message, contains('not verified'));
    expect(grip.available, lessThan(8.5625));
  });
  test('kick overlap and piece-end bounds have exact geometric boundaries', () {
    const stub = 40.0;
    final halfArc = math.pi * model.clr / 12;
    final end90 = b.calculateCurveEnd(stub: stub, clr: model.clr, pipeOD: od);
    for (final delta in [-1 / 16, 0.0, 1 / 16]) {
      final issues = fit.checkKickBenderFit(bender: model, stub: stub,
        pipeOD: od, angle: 30, center: end90 + halfArc + delta, pieceLength: 120);
      expect(issues.any((v) => v.code == 'curveOverlap'), delta < 0);
      final endIssues = fit.checkKickBenderFit(bender: model, stub: stub,
        pipeOD: od, angle: 30, center: 120 - halfArc + delta, pieceLength: 120);
      expect(endIssues.any((v) => v.code == 'curveOutsidePiece'), delta > 0);
    }
    final coupled = fit.checkKickBenderFit(bender: model, stub: stub,
      pipeOD: od, angle: 30, center: 118, pieceLength: 120);
    expect(coupled.any((v) => v.code == 'curveOutsidePiece'), isTrue);
  });
  test('custom and legacy generic 555 never inherit a verified shoe limit', () {
    for (final brand in ['Custom', 'Greenlee 555']) {
      final custom = b.Bender(brand: brand, conduitSize: '2.0',
        conduitType: b.ConduitType.emt, clr: 9.25, deduct: 15, gain: 6);
      expect(fit.minimum555Stub(custom), isNull);
      expect(fit.minimum555OffsetHeight(custom, 30), isNull);
      expect(fit.check90BenderFit(bender: custom, stub: 30,
          otherLeg: 30, pipeOD: od).single.code, 'stubUnknown');
    }
  });
  test('back-to-back checks both stubs and does not promise reversal works', () {
    final issues = fit.checkBackToBackBenderFit(bender: model,
      stub1: model.deduct + 1, stub2: model.deduct + 1,
      distance: 60, pipeOD: od);
    expect(issues.where((v) => v.code == 'stubMinimum'), hasLength(2));
    expect(issues.last.code, 'sequenceUnknown');
    expect(fit.checkBackToBackBenderFit(bender: model, stub1: 60, stub2: 60,
      distance: 10, pipeOD: od).any((v) => v.code == 'curveOverlap'), isTrue);
  });
  test('rack evaluates each size and preserves the notice through saved JSON', () {
    final rack = RackState();
    addTearDown(rack.dispose);
    rack.setPipeProgressionOffsets([0, 4], sizes: ['1"', '2"']);
    for (final size in ['1.0', '2.0']) {
      rack.assignBenderToSize(b.matchingBenderModels(brand: b.greenlee555ClassicBrand,
        conduitSize: size, conduitType: b.ConduitType.emt).single);
    }
    rack.setCalcMode(RackCalcMode.offset);
    rack.setOffsetInputs(distanceToObstruction: 30, offsetHeightValue: 8,
      overallLengthValue: 120, bendAngleValue: 30);
    expect(rack.benderFitWarning, contains('P1'));
    expect(rack.benderFitWarning, contains('P2'));
    expect(rack.benderFitWarning, contains('minimum 10"'));
    final saved = SavedBendResult.fromJson(jsonDecode(jsonEncode(rack.captureResult({}).toJson())));
    expect(saved.settings['benderFitWarning'], rack.benderFitWarning);
    rack.setOffsetInputs(distanceToObstruction: 30, offsetHeightValue: 12,
      overallLengthValue: 120, bendAngleValue: 30);
    expect(rack.benderFitWarning, isNot(contains('manufacturer minimum')));
    expect(rack.benderFitWarning, isNot(contains('Minimum end grip')));
    expect(saved.settings['benderFitWarning'], contains('minimum 10"'));
  });
  testWidgets('fit details expand on a small phone without hiding the next control', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ListView(children: [
      const BenderFitNotice(message: 'P1: Minimum stub 17.375 inches.'),
      TextButton(onPressed: () {}, child: const Text('Next Bend')),
    ]))));
    expect(find.text('Next Bend').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Check bender fit before bending'));
    await tester.pumpAndSettle();
    expect(find.text('P1: Minimum stub 17.375 inches.').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final screen in ['kick', 'back-to-back', 'offset', 'quick offset']) {
    testWidgets('$screen results display the new fit notice', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(430, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final Widget child = switch (screen) {
        'kick' => const Kick90Screen(),
        'back-to-back' => const BackToBack90ScreenV2(),
        _ => const OffsetStartingPointScreen(),
      };
      await tester.pumpWidget(MaterialApp(home: child));
      Future<void> tap(String text) async {
        final target = find.text(text).last;
        await tester.ensureVisible(target);
        await tester.pump();
        await tester.tap(target);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }
      await tap('Select Pipe Size');
      await tap('2"');
      await tap('Select Bender Brand');
      await tap(b.greenlee555ClassicBrand);
      final dynamic state = tester.state(find.byType(child.runtimeType));
      if (screen == 'kick') {
        state.stubCtrl.text = '9';
        state.kickCtrl.text = '12';
        state.angleCtrl.text = '30';
        state.legCtrl.text = '60';
      } else if (screen == 'back-to-back') {
        state.stub1Ctrl.text = '9';
        state.stub2Ctrl.text = '9';
        state.backToBackDistanceCtrl.text = '60';
      } else {
        await tap('DONE');
        if (screen == 'quick offset') {
          await tap('Quick');
          await tap('Standard Offset');
          state.offsetHeightCtl.text = '2';
        } else {
          await tap('Full');
          await tap('YES');
          state.distanceCtl.text = '30';
          state.offsetHeightCtl.text = '8';
          state.overallCtl.text = '120';
        }
        state.angleCtl.text = '30';
      }
      await tester.pump();
      state.calculate();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(BenderFitNotice), findsOneWidget);
      await tap('Check bender fit before bending');
      expect(find.textContaining('minimum'), findsWidgets);
      if (screen == 'kick') {
        expect(find.text('Mark A — Stub'), findsOneWidget);
        expect(find.text('Mark B — Kick'), findsOneWidget);
        expect(find.text('Mark C — Cut length'), findsOneWidget);
        await tap('Review measurements');
        expect(find.text('Leg Length'), findsOneWidget);
        expect(state.legCtrl.text, '60');
        await tester.tap(find.byTooltip('Show tips'));
        await tester.pump();
        expect(find.textContaining('before making the kick'), findsOneWidget);
        expect(find.text('Mark A — Stub'), findsNothing);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
    });
  }
  test('kick fit uses bend centers for every reference and excludes extension pipe', () {
    final reports = <String?>[];
    for (final method in b.BendingMethod.values) {
      final rack = RackState();
      addTearDown(rack.dispose);
      rack.setPipeProgressionOffsets([0, 4], sizes: ['2"', '2"']);
      rack.assignBenderToSize(model);
      rack.setCalcMode(RackCalcMode.kick90);
      rack.setKick90Inputs(stub: 60, height: 24, angle: 30, leg: 100,
        matchBendDistance: 24, gain: model.gain, takeup: model.deduct,
        clr: model.clr, pipeOD: od, method: method,
        style: Kick90RackStyle.sameAngle, size: '2"');
      reports.add(rack.benderFitWarning);
      expect(rack.benderFitWarning, contains('P1'));
      expect(rack.benderFitWarning, contains('P2'));
      expect(rack.benderFitWarning, contains('Bent piece requires'));
      expect(rack.benderFitWarning, isNot(contains('not verified')));
      final saved = SavedBendResult.fromJson(jsonDecode(jsonEncode(rack.captureResult({}).toJson())));
      expect(saved.settings['benderFitWarning'], rack.benderFitWarning);
    }
    expect(reports.toSet(), hasLength(1));
  });
}

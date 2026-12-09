import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/rack_builder_11.dart';
import 'package:pipe_and_wire_clean/kick_rack_handoff.dart';
import 'package:pipe_and_wire_clean/kick_angle_preview.dart';

RackState kickRack(double firstTail, {int count = 1}) {
  final model = b.matchingBenderModels(brand: b.greenlee555ClassicBrand,
    conduitSize: '2.0', conduitType: b.ConduitType.emt).single;
  final od = b.emtOD['2.0']!;
  // Independent developed-length budget: cut - center - half the kick arc.
  final leg = firstTail + 15 / math.sin(math.pi / 6) + od / 2 +
      math.pi * model.clr / 12 - 15 * math.tan(math.pi / 12);
  return RackState()
    ..setPipeProgressionOffsets(List.generate(count, (i) => i * 4.0),
      sizes: List.filled(count, '2"'))
    ..assignBenderToSize(model)
    ..setCalcMode(RackCalcMode.kick90)
    ..setKick90Inputs(stub: 36, height: 15, angle: 30, leg: leg,
      matchBendDistance: 24, gain: model.gain, takeup: model.deduct,
      clr: model.clr, pipeOD: od, method: b.BendingMethod.centerline,
      style: Kick90RackStyle.sameAngle, size: '2"');
}

void main() {
  for (final maximizeStub in [false, true]) {
  testWidgets('active kick angle Apply preserves ${maximizeStub ? 'MAX STUB' : 'manual stub'} intent', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final source = kickRack(8);
    final model = b.matchingBenderModels(brand: b.greenlee555ClassicBrand,
      conduitSize: '2.0', conduitType: b.ConduitType.emt).single;
    addTearDown(source.dispose);
    final rack = RackState();
    addTearDown(rack.dispose);
    await tester.pumpWidget(MaterialApp(home: ChangeNotifierProvider.value(
      value: rack, child: RackBuilderScreen(
        initialKick: KickRackHandoff(stub: 36, height: 15, angle: 30,
          leg: source.kickLegLength, markA: source.current.markA,
          markB: source.current.markB, cut: source.current.ol,
          bender: model, method: b.BendingMethod.centerline),
        initialPipeCount: 1, initialPipeSizes: const ['2"'], initialSpacing: 4,
        initialSpacingIsC2C: true, boxLayoutConduitType: 'EMT'),
    )));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    var usedMaxStub = false;
    for (var i = 0; i < 3 && find.text('CALCULATE').evaluate().isEmpty; i++) {
      if (maximizeStub && find.text('MAX STUB').evaluate().isNotEmpty) {
        await tester.ensureVisible(find.text('MAX STUB').first);
        await tester.tap(find.text('MAX STUB').first);
        await tester.pump();
        usedMaxStub = true;
      }
      await tester.ensureVisible(find.text('Continue').last);
      await tester.tap(find.text('Continue').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(usedMaxStub, maximizeStub);
    await tester.ensureVisible(find.text('CALCULATE'));
    await tester.tap(find.text('CALCULATE'));
    await tester.pump();
    final mark = find.byKey(const ValueKey('rack-result-Mark B'));
    await tester.ensureVisible(mark);
    await tester.pump();
    expect(tester.widget<Text>(mark).style?.color, Colors.orangeAccent);
    final tail = tester.widget<Text>(find.byKey(const ValueKey('rack-result-Straight after kick')));
    expect(tail.data, '8"');
    expect(tail.style?.color, Colors.orangeAccent);
    final beforeAngle = rack.kickAngle;
    final beforeStub = rack.kickStubLength;
    final beforeMarks = rack.current.markB;
    final beforeStages = rack.runSequence.length;
    final beforeId = rack.runSequence.last.id;
    Future<void> tapVisible(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(finder);
      await tester.pump(const Duration(milliseconds: 350));
    }
    final notice = find.text('Check bender fit before bending').first;
    await tapVisible(notice);
    final toggle = find.byKey(const ValueKey('kick-angle-toggle'));
    await tapVisible(toggle);
    final chooser = tester.widget<KickAnglePreview>(find.byType(KickAnglePreview));
    final candidate = chooser.options.firstWhere((o) => o.enabled && o.angle != beforeAngle);
    final chip = find.byKey(ValueKey('kick-angle-${candidate.angle}'));
    await tapVisible(chip);
    expect(rack.kickAngle, beforeAngle);
    expect(rack.current.markB, beforeMarks);
    expect(rack.kickStubLength, beforeStub);
    final cancel = find.byKey(const ValueKey('kick-angle-cancel'));
    await tapVisible(cancel);
    expect(rack.current.markB, beforeMarks);
    await tapVisible(toggle);
    await tapVisible(chip);
    final apply = find.byKey(const ValueKey('kick-angle-apply'));
    await tapVisible(apply);
    expect(rack.kickAngle, candidate.angle);
    expect(rack.current.markB, candidate.markB);
    expect(rack.runSequence.length, beforeStages);
    expect(rack.runSequence.last.id, beforeId);
    expect(rack.runSequence.last.savedResult!.inputs['Kick angle'], candidate.angle);
    if (maximizeStub) {
      expect(rack.allConduits.map((p) => p.ol).reduce(math.max), closeTo(120, 1e-8));
      expect(rack.kickStubLength, (candidate as RackKickAngleOption).stubLength);
      expect(rack.runSequence.last.savedResult!.settings['kickMaxStub'], 'true');
    } else {
      expect(rack.kickStubLength, beforeStub);
      expect(rack.runSequence.last.savedResult!.settings['kickMaxStub'], isNull);
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
  }

  for (final (tail, color) in <(double, Color)>[
    (-2, Colors.redAccent), (8, Colors.orangeAccent), (24, Colors.white),
  ]) {
    testWidgets('saved kick with $tail inches after curve highlights only the affected result', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final source = kickRack(tail);
      addTearDown(source.dispose);
      final saved = source.captureResult({'view': 'kick90', 'style': 'Same Angle 2',
        'kickDirection': 'right', 'kickVertical': 'up',
        'spacingMode': 'Center to center', 'enteredSpacing': '4"'});
      final rack = RackState.fromSavedResult(saved);
      addTearDown(rack.dispose);
      await tester.pumpWidget(MaterialApp(home: ChangeNotifierProvider.value(
        value: rack, child: RackBuilderScreen(savedResult: saved))));
      await tester.pump();
      Color? rowColor(String label, String value) {
        final row = find.ancestor(of: find.text(label), matching: find.byType(Row)).first;
        return tester.widget<Text>(find.descendant(of: row, matching: find.text(value))).style?.color;
      }
      expect(rowColor('Mark B', RackState.inchFmt(saved.pipes.first.markB)), color);
      // The cut fits stock in these fixtures: a bad tail must not flag C.
      expect(rowColor('Mark C / Cut', RackState.inchFmt(saved.pipes.first.markC)), Colors.white);
      expect(find.text('Straight after kick'), tail < 12 ? findsOneWidget : findsNothing);
      if (tail < 0) expect(find.text('Short by 2"'), findsOneWidget);
      expect(rack.current.markB, saved.pipes.first.markB);
      expect(rack.current.ol, saved.pipes.first.markC);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  test('fit findings belong to each pipe and clear when more leg is available', () {
    final rack = kickRack(16, count: 2);
    final longer = kickRack(28, count: 2);
    addTearDown(rack.dispose);
    addTearDown(longer.dispose);
    bool short(RackState r, int index) => r.kickBenderFitFindingsFor(r.allConduits[index])
      .any((f) => f.code == 'shortKickTail');
    expect(short(rack, 0), isFalse);
    expect(short(rack, 1), isTrue);
    expect(short(longer, 0), isFalse);
    expect(short(longer, 1), isFalse);
  });

  test('five identical overlap warnings become one problem and action', () {
    final model = b.matchingBenderModels(brand: 'Ideal', conduitSize: '0.75',
      conduitType: b.ConduitType.emt).single;
    final rack = RackState()
      ..setPipeProgressionOffsets([0, 2, 4, 6, 8], sizes: List.filled(5, '3/4"'))
      ..assignBenderToSize(model)
      ..setCalcMode(RackCalcMode.kick90)
      ..setKick90Inputs(stub: 48 + 9/16, height: 3, angle: 45, leg: 50,
        matchBendDistance: 24, gain: model.gain, takeup: model.deduct,
        clr: model.clr, pipeOD: b.emtOD['0.75']!, method: b.BendingMethod.notch,
        style: Kick90RackStyle.sameAngleSamePlane, size: '3/4"');
    addTearDown(rack.dispose);
    expect(rack.benderFitWarning, contains('P5'));
    expect(rack.kickFitWarningSummary,
      'The kick is too close to the 90. Try another angle to move the bends farther apart.');
    // Saved review gets the same concise presentation without changing its marks.
    final saved = rack.captureResult({});
    final review = RackState.fromSavedResult(saved);
    addTearDown(review.dispose);
    expect(review.kickFitWarningSummary, rack.kickFitWarningSummary);
    expect(saved.settings['benderFitWarning'], contains('P5'));
    expect(rack.previewKickAngles().singleWhere((o) => o.angle == 45).enabled, isFalse);
  });

  test('short-tail summary uses the worst pipe once and preserves harder failures', () {
    final short = kickRack(16, count: 2);
    final outside = kickRack(-2, count: 2);
    final clear = kickRack(28, count: 2);
    addTearDown(short.dispose);
    addTearDown(outside.dispose);
    addTearDown(clear.dispose);
    expect(short.kickFitWarningSummary, contains('The shortest leg after the kick is'));
    expect(short.kickFitWarningSummary, contains('planning margin'));
    expect(short.kickFitWarningSummary, isNot(contains('P1')));
    expect(outside.kickFitWarningSummary, contains('does not fit on the cut piece'));
    expect(outside.kickFitWarningSummary, isNot(contains('planning margin')));
    expect(clear.kickFitWarningSummary, isNull);
  });
}

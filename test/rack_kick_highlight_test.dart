import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/rack_builder_11.dart';
import 'package:pipe_and_wire_clean/kick_rack_handoff.dart';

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
  testWidgets('active kick results show the short tail beside the orange Mark B', (tester) async {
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
    for (var i = 0; i < 3 && find.text('CALCULATE').evaluate().isEmpty; i++) {
      await tester.ensureVisible(find.text('Continue').last);
      await tester.tap(find.text('Continue').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }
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
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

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
}

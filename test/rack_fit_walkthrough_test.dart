import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;
import 'package:pipe_and_wire_clean/bender_fit.dart' as fit;
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/remembered_bender_setup.dart';

void main() {
  final model = b.matchingBenderModels(brand: b.greenlee555ClassicBrand,
      conduitSize: '2.0', conduitType: b.ConduitType.emt).single;

  test('four-pipe Classic 90 uses known diameter without kick setup', () {
    final rack = RackState();
    addTearDown(rack.dispose);
    rack.setPipeProgressionOffsets([0, 4.197, 8.394, 12.591],
        sizes: ['2"', '2"', '2"', '2"']);
    rack.assignBenderToSize(model);
    rack.setCalcMode(RackCalcMode.parallel90);
    rack.setStubLength(52);
    rack.setLegLength(40);
    expect(model.deduct, 15.375);
    expect(rack.benderFitWarning, isNull);
    rack.setStubLength(10);
    expect(rack.benderFitWarning, contains('Bend geometry needs at least 10 3/8"'));
    expect(rack.benderFitWarning, isNot(contains('missing')));
  });

  test('routine kick is quiet; short tail is fractional and actionable', () {
    List<fit.BenderFitFinding> check(double tail) => fit.checkKickBenderFit(
      bender: model, stub: 40.9375, pipeOD: b.emtOD['2.0']!, angle: 30,
      center: 120 - tail - math.pi * model.clr / 12, pieceLength: 120);
    expect(fit.benderFitText(check(33.767)), isNull);
    expect(fit.benderFitText(check(12)), isNull);
    final short = fit.benderFitText(check(11.959));
    expect(short, contains('Only 11 15/16"'));
    expect(short, isNot(contains('not verified')));
    expect(short, isNot(contains('.959')));
    expect(fit.benderFitText(check(-1)), contains('extends beyond this piece'));
  });

  test('reference notes stay available without creating a warning card', () {
    final findings = fit.check90BenderFit(bender: model, stub: 52,
      otherLeg: 60, pipeOD: b.emtOD['2.0']!, pieceLength: 105);
    expect(findings.any((item) => item.code == 'endGripUnknown'), isTrue);
    expect(fit.benderFitText(findings), isNull);
  });

  testWidgets('Change Bender stays white under a purple Material theme', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: ThemeData(
      colorSchemeSeed: Colors.purple), home: Scaffold(body:
        CurrentBenderSetup(bender: model, onChange: () {}))));
    final button = tester.widget<TextButton>(find.widgetWithText(TextButton, 'Change Bender'));
    expect(button.style!.foregroundColor!.resolve({}), Colors.white);
  });
}

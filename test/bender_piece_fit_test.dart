import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;
import 'package:pipe_and_wire_clean/bender_fit.dart' as fit;
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/saved_bend_result.dart';

void main() {
  final model = b.matchingBenderModels(brand: b.greenlee881CtOneShotBrand,
    conduitSize: '3.0', conduitType: b.ConduitType.emt).single;

  test('curve-end check uses actual cut, not a coupled extension', () {
    final halfArc = math.pi * model.clr / 12;
    for (final delta in [-1 / 16, 0.0, 1 / 16]) {
      final findings = fit.checkBendPiece(bender: model,
        centers: [60 - halfArc + delta], angles: [30], pieceLength: 60);
      expect(findings.any((f) => f.code == 'curveOutsidePiece'), delta > 0);
    }
    final short = fit.checkBendPiece(bender: model, centers: [65],
      angles: [30], pieceLength: 60);
    final long = fit.checkBendPiece(bender: model, centers: [65],
      angles: [30], pieceLength: 120);
    expect(short.any((f) => f.code == 'curveOutsidePiece'), isTrue);
    expect(long.any((f) => f.code == 'curveOutsidePiece'), isFalse);
    expect(long.any((f) => f.code == 'endGripUnknown'), isTrue);
  });

  test('oversize bent piece cannot borrow bending room from next stick', () {
    final findings = fit.checkBendPiece(bender: model, centers: [130],
      angles: [30], pieceLength: 150);
    expect(findings.map((f) => f.code), containsAll(['pieceLength', 'curveOutsidePiece', 'endGripUnknown']));
    expect(fit.checkBendPiece(bender: model, centers: [double.nan],
      angles: [30], pieceLength: 120).single.code, 'invalid');
  });

  test('offset minimum and stock bounds are independent checks', () {
    final findings = fit.checkOffsetBenderFit(bender: model,
      height: 6, angle: 30, centers: [110, 122], pieceLength: 120);
    expect(findings.map((f) => f.code), containsAll(['offsetMinimum', 'curveOutsidePiece', 'endGripUnknown']));
  });

  test('rack offset fit is independent of hook/notch/arrow mark references', () {
    final reports = <String?>[];
    for (final reference in [
      for (final method in b.BendingMethod.values) (method, false),
      (b.BendingMethod.centerline, true),
    ]) {
      final rack = RackState();
      addTearDown(rack.dispose);
      rack.setPipeProgressionOffsets([0, 4], sizes: ['3"', '3"']);
      rack.assignBenderToSize(model);
      rack.setBendingMethod(reference.$1, arrow: reference.$2);
      rack.setCalcMode(RackCalcMode.offset);
      rack.setOffsetInputs(distanceToObstruction: 140, offsetHeightValue: 12,
        overallLengthValue: 120, bendAngleValue: 30);
      reports.add(rack.benderFitWarning);
    }
    expect(reports.toSet(), hasLength(1));
    expect(reports.first, contains('P2'));
    expect(reports.first, contains('beyond this piece'));
  });

  test('saved panel warning uses bent drop ending at coupling', () {
    final rack = RackState();
    addTearDown(rack.dispose);
    rack.setPipeProgressionOffsets([0, 4], sizes: ['3"', '3"']);
    rack.assignBenderToSize(model);
    rack.setCalcMode(RackCalcMode.parallel90);
    rack.setStubLength(60);
    rack.setLegLength(150);
    expect(rack.benderFitWarning, contains('Bent piece requires'));
    final saved = SavedBendResult.fromJson(jsonDecode(jsonEncode(
      rack.captureResult({}, panelBentDrop: 60, panelStraightCuts: [90]).toJson())));
    expect(saved.settings['benderFitWarning'], isNot(contains('Bent piece requires')));
    expect(saved.settings['benderFitWarning'], rack.benderFitWarningFor(panelBentDrop: 60));
    expect(saved.settings['benderFitWarning'], isNull);
    final before = saved.settings['benderFitWarning'];
    rack.setLegLength(200);
    expect(saved.settings['benderFitWarning'], before);
  });
}

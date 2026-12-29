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

  test('two-inch offset checks actual hand bender radius in Quick and Full', () {
    final hand = b.matchingBenderModels(brand: 'Ideal', conduitSize: '1.25',
        conduitType: b.ConduitType.emt).single;
    for (final centers in <List<double>?>[null, [24, 20], [20, 24]]) {
      final findings = fit.checkOffsetBenderFit(bender: hand,
        height: 2, angle: 30, centers: centers);
      final overlap = findings.singleWhere((f) => f.code == 'curveOverlap');
      expect(overlap.available, closeTo(4, 1e-9));
      expect(overlap.limit, closeTo(math.pi * hand.clr / 6, 1e-9));
    }
    expect(fit.benderFitText(fit.checkOffsetBenderFit(bender: hand,
      height: 2, angle: 10)), isNull);

    final smallHand = b.matchingBenderModels(brand: 'Ideal', conduitSize: '0.5',
        conduitType: b.ConduitType.emt).single;
    final advice = fit.checkOffsetBenderFit(bender: smallHand, height: 2, angle: 30);
    expect(advice.any((f) => f.code == 'smallOffsetGuidance'), isTrue);
    expect(advice.any((f) => f.code == 'curveOverlap'), isFalse);
    expect(fit.benderFitText(fit.checkOffsetBenderFit(bender: smallHand,
      height: 8, angle: 30)), isNull);
  });

  test('three-point saddle uses the larger center bend and actual marks', () {
    for (final size in ['0.5', '1.0']) {
      final hand = b.matchingBenderModels(brand: 'Ideal', conduitSize: size,
          conduitType: b.ConduitType.emt).single;
      List<fit.BenderFitFinding> findings(double angle, {bool reverse = false}) {
        final saddle = b.calculateSaddle3Point(centerDistance: 30, height: 1,
          angleDeg: angle, pipeOD: b.emtOD[size]!, clr: hand.clr,
          deduct: hand.deduct, runLength: 100, method: b.BendingMethod.centerline);
        final centers = [saddle.markA, saddle.markB, saddle.markC];
        return fit.checkThreePointSaddleFit(bender: hand, height: 1,
          outsideAngle: angle, centers: reverse ? centers.reversed.toList() : centers,
          pieceLength: saddle.cutLength);
      }
      for (final reverse in [false, true]) {
        expect(findings(22.5, reverse: reverse).any((f) => f.code == 'curveOverlap'),
          size == '1.0');
        expect(fit.benderFitText(findings(15, reverse: reverse)), isNull);
      }
    }
  });

  test('adjacent-curve check includes all four saddle marks at exact boundary', () {
    final minimum = math.pi * model.clr / 6;
    for (final delta in [-1 / 16, 0.0, 1 / 16]) {
      final centers = [10.0, 30.0, 30.0 + minimum + delta, 70.0];
      for (final marks in [centers, centers.reversed.toList()]) {
        final findings = fit.checkAdjacentBendClearance(bender: model,
          centers: marks, angles: [30, 30, 30, 30]);
        expect(findings.any((f) => f.code == 'curveOverlap'), delta < 0);
      }
    }
  });

  test('1818 chart limits depend on size, material and angle', () {
    final rigid = b.matchingBenderModels(brand: 'Greenlee 1818', conduitSize: '1.0',
      conduitType: b.ConduitType.rigid).single;
    final emt = b.matchingBenderModels(brand: 'Greenlee 1818', conduitSize: '2.0',
      conduitType: b.ConduitType.emt).single;
    expect(fit.minimumBenderOffsetHeight(rigid, 30), 3.39);
    expect(fit.minimumBenderOffsetHeight(emt, 30), 4.75);
    expect(fit.minimumBenderOffsetHeight(rigid, 10), isNull);
    for (final delta in [-1 / 16, 0.0, 1 / 16]) {
      final issues = fit.checkOffsetBenderFit(bender: rigid, height: 3.39 + delta, angle: 30);
      expect(issues.any((f) => f.code == 'offsetMinimum'), delta < 0);
      final saddle = fit.checkThreePointSaddleFit(bender: rigid,
        height: 3.39 + delta, outsideAngle: 30, centers: [20, 40, 60], pieceLength: 100);
      expect(saddle.any((f) => f.code == 'saddleMinimum'), delta < 0);
    }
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

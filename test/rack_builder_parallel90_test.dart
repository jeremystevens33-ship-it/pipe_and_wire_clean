import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' show BendingMethod;
import 'package:pipe_and_wire_clean/rack_state.dart';

RackState buildRack(List<double> offsets, {String direction = 'right'}) {
  final rack = RackState();
  rack.setPipeProgressionOffsets(offsets,
      sizes: List.filled(offsets.length, '1"'));
  rack.setParallel90Direction(direction);
  rack.setParallel90BenderData(gain: 4, takeup: 9.5);
  rack.setStubLength(66);
  rack.setLegLength(54);
  return rack;
}

void main() {
  test('Max Pipe rounds the short-rise stub up for the assigned bender', () {
    final rack = RackState()
      ..setPipeProgressionOffsets([0], sizes: ['2"'])
      ..setParallel90BenderData(gain: 6, takeup: 16.125, clr: 9, pipeOD: 2.197);
    addTearDown(rack.dispose);
    final plan = rack.planBoxStart90(
      rise: 247.197, run: 0, fullStick: true, horizontalSupport: 24,
    )!;
    expect(plan.stub, 29);
    expect(plan.leg, 97);
    expect(plan.riserCuts.first, 120);
    expect(plan.riserCuts.last, closeTo(98.197, .001));
  });

  test('A 60-inch approach and 92 3/8-inch panel drop use two pieces',
      () {
    final rack = RackState()
      ..setConduitType('RMC')
      ..setPipeProgressionOffsets([0], sizes: ['2"'])
      ..setParallel90Direction('down')
      ..setParallel90BenderData(gain: 6.238, takeup: 16.125, clr: 9, pipeOD: 2.375)
      ..setStubLength(60)
      ..setLegLength(92.375);
    addTearDown(rack.dispose);
    expect(RackState.inchFmt(rack.current.ol), '146 1/8"');
    final split = rack.planPanelDrop90(null)!;
    expect(RackState.inchFmt(split.straightCuts.single), '26 1/8"');
    final saved = rack.captureResult({'panelEntryAboveFloor': '72'},
        panelBentDrop: split.bentDrop, panelStraightCuts: split.straightCuts);
    expect(saved.pipes.single.markA, 43.875);
    expect(saved.pipes.single.measureFromTail, isFalse);
    expect(saved.pipes.single.markC, closeTo(120, 1e-8));
    expect(rack.planPanelDrop90(80), isNull);
    expect(rack.planPanelDrop90(50)!.straightCuts, [42.375]);
    rack.addBendSegment('90° Rack', 90, rack.current.ol,
        stub: 60, leg: 92.375, direction: 'down', savedResult: saved);
    expect(rack.supportRunLength, 152.375);
    expect(rack.projectMaterialSummary.sticks, 2);
    expect(rack.projectMaterialSummary.couplings, 1);
  });

  for (final sample in [
    (size: '1"', od: 1.163, spacing: 3.0, clr: 7.0, takeup: 8.0, gain: 4.167,
      fromBox: false, kick: 'up', turn: 'right', before: 48.0, panel: 79.0,
      back: 109.163, drop: 30.163, inside: 0, markA: 22.163, cut: 73.996),
    (size: '2"', od: 2.197, spacing: 4.0, clr: 9.1875, takeup: 15.0, gain: 6.145,
      fromBox: true, kick: 'down', turn: 'left', before: 54.0, panel: 96.0,
      back: 126.197, drop: 30.197, inside: 2, markA: 15.197, cut: 78.052),
  ]) {
    test('Floor-to-panel walkthrough with ${sample.size} EMT and a kick ${sample.kick}', () {
      final rack = RackState()
        ..setPipeProgressionOffsets([0, sample.spacing, 2 * sample.spacing],
            sizes: List.filled(3, sample.size))
        ..setParallel90BenderData(gain: sample.gain, takeup: sample.takeup,
            clr: sample.clr, pipeOD: sample.od);
      addTearDown(rack.dispose);
      if (sample.fromBox) {
        rack
          ..setFloorReference(142.375, fromBox: false, strutToTop: false)
          ..setFloorReference(66, fromBox: true)
          ..setIsFromBox(true);
        final plan = rack.planBoxStart90(
            rise: 80.197, run: 38.375, fullStick: false, horizontalSupport: 24)!;
        rack
          ..addBendSegment('90° Up (Box Transition)', 90, plan.stub + plan.leg,
              stub: plan.stub, leg: plan.leg, multiplier: 3, riserCuts: plan.riserCuts,
              savedResult: rack.captureResult({
                'boxToRack': '80.197', 'boxRackReference': 'Top of rack',
              }))
          ..setIsFromBox(false);
        expect(rack.floorElevation!.bottom, closeTo(144, 1e-8));
      } else {
        rack
          ..setFloorReference(96, fromBox: false, strutToTop: true)
          ..addStraightSegment(48, multiplier: 3);
      }
      rack
        ..setCalcMode(RackCalcMode.kick90)
        ..setKick90Inputs(stub: 24, height: 12, angle: 30, leg: 64,
            matchBendDistance: 0, gain: sample.gain, takeup: sample.takeup,
            clr: sample.clr, pipeOD: sample.od, method: BendingMethod.centerline,
            style: Kick90RackStyle.sameAngle);
      expect(rack.allConduits.every((pipe) => pipe.ol < 120), isTrue);
      rack
        ..addBendSegment('Kick 90', 120, 88, stub: 24, leg: 64,
            direction: sample.turn, multiplier: 3, savedResult: rack.captureResult({
              'view': 'kick90', 'kickVertical': sample.kick,
            }))
        ..addStraightSegment(120, multiplier: 3)
        ..beginParallel90Continuation()
        ..setCalcMode(RackCalcMode.parallel90)
        ..setParallel90Direction('down')
        ..setStubLength(sample.before);
      final back = rack.floorElevation!.backOfDown90!;
      expect(back, closeTo(sample.back, 1e-8));
      rack.setLegLength(back - sample.panel);
      expect(rack.legLength, closeTo(sample.drop, 1e-8));
      expect(rack.parallel90InsidePipeIndex, sample.inside);
      expect(rack.parallel90ClearanceWarning, isNull);
      final inside = rack.allConduits[sample.inside];
      final outside = rack.allConduits[2 - sample.inside];
      expect(inside.measureFromTail, isTrue);
      expect(inside.markA, closeTo(sample.markA, 1e-8));
      expect(inside.ol, closeTo(sample.cut, 1e-8));
      expect(outside.markA, closeTo(sample.markA + 2 * sample.spacing, 1e-8));
      expect(outside.ol, closeTo(sample.cut + 4 * sample.spacing, 1e-8));
      rack.addBendSegment('90° Rack', 90, inside.ol, stub: sample.before,
          leg: rack.legLength, direction: 'down', multiplier: 3);
      expect(rack.floorElevation!.top, closeTo(sample.panel, 1e-8));
      expect(rack.floorElevation!.bottom, closeTo(sample.panel, 1e-8));
    });
  }

  test('Floor datum follows the selected strut edge and support depth', () {
    final rack = buildRack([0, 3]);
    addTearDown(rack.dispose);
    rack.setFloorReference(144, fromBox: false, strutToTop: false);
    expect(rack.floorElevation!.bottom, closeTo(145.625, 1e-8));
    expect(rack.floorElevation!.top, closeTo(145.625 + 1.163, 1e-8));
    rack.setSupportDepth(0.875);
    expect(rack.floorElevation!.bottom, closeTo(144.875, 1e-8));
    rack.setFloorStrutEdge(true);
    expect(rack.startingRackAboveFloor, 144.875);
    expect(rack.floorElevation!.bottom, closeTo(144.875, 1e-8));
  });

  test('Tracks an existing rack from the finished floor through a wall kick and drop', () {
    final rack = buildRack([0, 2, 5]);
    addTearDown(rack.dispose);
    rack.setFloorReference(78, fromBox: false);
    expect(rack.floorElevation!.top, closeTo(78, 1e-8));
    rack.setKick90RackStyle(Kick90RackStyle.sameAngle);
    rack.kickHeight = 18;
    rack.addBendSegment('Kick 90', 120, 81,
        stub: 21, leg: 60, direction: 'right', multiplier: 3,
        savedResult: rack.captureResult({'view': 'kick90', 'kickVertical': 'up'}));
    rack.addStraightSegment(60, multiplier: 3);
    expect(rack.floorElevation!.top, closeTo(101, 1e-8));
    expect(rack.floorElevation!.bottom, closeTo(96 - 1.163, 1e-8));
    expect(rack.floorElevation!.backOfDown90, closeTo(96, 1e-8));
    rack.addBendSegment('90° Rack', 90, 53,
        stub: 40, leg: 17, direction: 'down', multiplier: 3);
    expect(rack.floorElevation!.top, closeTo(79, 1e-8));
    expect(rack.floorElevation!.bottom, closeTo(79, 1e-8));
    expect(rack.floorElevation!.backOfDown90, isNull);
  });

  test('The starting box datum honors the recorded top or bottom rack reference', () {
    for (final reference in ['Top of rack', 'Bottom of rack']) {
      final rack = buildRack([0, 3]);
      addTearDown(rack.dispose);
      rack.setFloorReference(30, fromBox: true);
      rack.setIsFromBox(true);
      rack.addBendSegment('90° Up (Box Transition)', 90, 110,
          stub: 60, leg: 54, multiplier: 2,
          savedResult: rack.captureResult({
            'boxToRack': '60', 'boxRackReference': reference,
          }));
      final height = rack.floorElevation!;
      if (reference == 'Top of rack') {
        expect(height.top, closeTo(90, 1e-8));
        expect(height.bottom, closeTo(90 - 1.163, 1e-8));
      } else {
        expect(height.top, closeTo(90 + 1.163, 1e-8));
        expect(height.bottom, closeTo(90, 1e-8));
      }
    }
  });

  for (final (kick, style) in [
    ('up', Kick90RackStyle.sameAngle), ('down', Kick90RackStyle.sameAngle),
    ('up', Kick90RackStyle.sameStart), ('down', Kick90RackStyle.sameStart),
  ]) {
    test('A $kick $style wall rack graduates vertical 90s after two straights', () {
      final rack = buildRack([0, 2, 5]);
      addTearDown(rack.dispose);
      rack.setKick90RackStyle(style);
      rack.addBendSegment('Kick 90', 120, 81,
          stub: 21, leg: 60, direction: 'left', multiplier: 3,
          savedResult: rack.captureResult({
            'view': 'kick90', 'kickVertical': kick,
          }));
      expect(rack.runSequence.single.isWallPlaneKick, isTrue);
      rack.addStraightSegment(48, multiplier: 3);
      rack.addStraightSegment(60, multiplier: 3);
      rack.beginParallel90Continuation();
      expect(rack.parallel90OnWall, isTrue);
      for (final direction in ['up', 'down', 'left', 'right']) {
        rack.setParallel90Direction(direction);
        final expected = switch (direction) {
          'up' => kick == 'up' ? [126, 122, 116] : [116, 120, 126],
          'down' => kick == 'up' ? [116, 120, 126] : [126, 122, 116],
          _ => [116, 116, 116],
        };
        expect(rack.allConduits.map((p) => p.ol), expected);
        expect(rack.allConduits.map((p) => p.markA),
            expected.map((cut) => 44.5 + (cut - 116) / 2));
      }
      rack.addBendSegment('90° Rack', 90, 116,
          stub: 66, leg: 54, direction: 'down', multiplier: 3);
      expect(rack.supportRunLength, 81 + 48 + 60 + 66 + 54);
      rack.beginParallel90Continuation();
      expect(rack.parallel90OnWall, isFalse);
    });
  }

  test('strut suggestion rounds up to an even inch after end allowances', () {
    expect(RackState.suggestedStrutLength(32.75), 36);
    expect(RackState.suggestedStrutLength(32.875), 38);
  });

  test('reported 66-inch stub and 2 5/16 centers reproduce overflow', () {
    final rack = buildRack([0, 2.3125, 4.625]);
    expect(rack.allConduits.map((p) => p.ol), [116, 120.625, 125.25]);
    expect(rack.allConduits.map((p) => p.markA), [44.5, 46.8125, 49.125]);
    rack.setLegLength(rack.parallel90MaxLegLength);
    expect(rack.allConduits.map((p) => p.ol), [110.75, 115.375, 120]);
    expect(rack.stubLength, 66);
  });

  for (final direction in ['left', 'right', 'up', 'down']) {
    for (final count in [3, 6]) {
      test('MAX PIPE uses result lengths for $direction, $count pipes', () {
        final rack = buildRack(
            List.generate(count, (i) => i * 2.315), direction: direction);
        rack.allConduits[1].benderGain = 2;
        rack.forceRefresh();
        rack.setLegLength(rack.parallel90MaxLegLength);
        expect(rack.allConduits.map((p) => p.ol).reduce(math.max),
            closeTo(120, 0.000001));
      });
    }
  }
}

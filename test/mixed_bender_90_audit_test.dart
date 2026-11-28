import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;

void main() {
  test('material changes discard every incompatible bender override', () {
    final rack = RackState();
    addTearDown(rack.dispose);
    rack.setPipeProgressionOffsets([0, 4, 8, 12], sizes: List.filled(4, '2"'));
    final rigid = b.benderDatabase.firstWhere((v) => v.brand == b.greenlee555ClassicBrand &&
        v.conduitSize == '2.0' && v.conduitType == b.ConduitType.rigid);
    final emt = b.benderDatabase.firstWhere((v) => v.brand == b.greenlee555ClassicBrand &&
        v.conduitSize == '2.0' && v.conduitType == b.ConduitType.emt);
    rack.setConduitType('RMC');
    rack.assignBenderToSize(rigid);
    expect(rack.allConduits.map((p) => p.benderTakeup), everyElement(rigid.deduct));
    rack.setConduitType('EMT');
    expect(rack.allConduits.map((p) => p.benderTakeup), everyElement(isNull));
    expect(rack.allConduits.map((p) => p.benderOverridden), everyElement(isFalse));
    rack.assignBenderToSize(emt);
    expect(rack.allConduits.map((p) => p.benderTakeup), everyElement(emt.deduct));
    rack.setConduitType('EMT');
    expect(rack.allConduits.map((p) => p.benderTakeup), everyElement(emt.deduct));
    rack.setConduitType('RMC');
    expect(rack.allConduits.map((p) => p.benderTakeup), everyElement(isNull));
  });

  test('bender reset clears its whole size group and preserves other sizes and history', () {
    final rack = RackState();
    addTearDown(rack.dispose);
    rack.setPipeProgressionOffsets([0, 4, 8, 12], sizes: ['2"', '2"', '2"', '1"']);
    final large = b.benderDatabase.firstWhere((v) => v.brand == b.greenlee555ClassicBrand &&
        v.conduitSize == '2.0' && v.conduitType == b.ConduitType.emt);
    final small = b.benderDatabase.firstWhere((v) => v.brand == 'Ideal' &&
        v.conduitSize == '1.0' && v.conduitType == b.ConduitType.emt);
    rack.assignBenderToSize(large);
    rack.assignBenderToSize(small);
    rack.setStubLength(60);
    rack.setLegLength(30);
    final saved = rack.captureResult({});
    rack.clearBenderForSize('2.0', b.ConduitType.emt);
    expect(rack.allConduits.take(3).map((p) => p.benderTakeup), everyElement(isNull));
    expect(rack.allConduits.take(3).map((p) => p.benderCLR), everyElement(isNull));
    expect(rack.allConduits.last.benderTakeup, small.deduct);
    expect(saved.pipes.take(3).map((p) => p.takeup), everyElement(large.deduct));
    rack.forceRefresh();
    expect(rack.allConduits.take(3).map((p) => p.benderTakeup), everyElement(isNull));
  });

  test('mixed 1818 and 881 rack warns before all pipes can use one end', () {
    final rack = RackState();
    const sizes = ['2"', '1"', '4"', '3"'];
    const keys = ['2.0', '1.0', '4.0', '3.0'];
    rack.setPipeProgressionOffsets([0, 5, 15.5, 21.5], sizes: sizes);
    rack.setPipeODs({
      for (var i = 0; i < keys.length; i++) i: b.emtOD[keys[i]]!,
    });
    for (var i = 0; i < sizes.length; i++) {
      rack.assignBenderToSize(b.benderDatabase.firstWhere((bender) =>
          bender.brand == (i < 2 ? 'Greenlee 1818' : b.greenlee881CtOneShotBrand) &&
          bender.conduitSize == keys[i] &&
          bender.conduitType == b.ConduitType.emt));
    }
    rack.setParallel90Direction('left');
    rack.setStubLength(50);
    rack.setLegLength(9.875);

    final twoInch = rack.allConduits.first;
    final fourInch = rack.allConduits[2];
    // The old short-end rule would give -6 7/8 for the 4-inch pipe.
    expect(9.875 + 15.5 - fourInch.benderTakeup!, -6.875);
    expect(fourInch.markA, -6.875);
    expect(fourInch.measureFromTail, isTrue);
    expect(fourInch.ol, closeTo(50 + 9.875 + 31 - fourInch.benderGain!, 1e-8));
    // The 2-inch leg is shorter than the outside radius of the shoe.
    expect(twoInch.markA, -5.125);
    expect(rack.parallel90ClearanceWarning, startsWith('P1 (2")'));
    expect(rack.parallel90ClearanceWarning,
        contains('Distance After 90 to at least 10 5/16"'));
    expect(rack.parallel90MeasuringEndGuide, isNull);
    expect(rack.parallel90MinimumLegLength, 10.3125);
    expect(rack.captureResult({}).settings['parallel90ClearanceWarning'],
        rack.parallel90ClearanceWarning);

    rack.setLegLength(11);
    expect(twoInch.markA, 35);
    expect(twoInch.measureFromTail, isFalse);
    expect(rack.parallel90ClearanceWarning, isNull);
    expect(rack.allConduits.every((pipe) => !pipe.measureFromTail), isTrue);
    expect(rack.parallel90MeasuringEndGuide, isNull);

    rack.setStubLength(16);
    rack.setLegLength(16);
    expect(rack.parallel90ClearanceWarning,
        contains('Distance to Back of 90 or Distance After 90 to at least 17"'));
  });

  test('six 2-inch conduits require more leg than MAX PIPE at 80 inches', () {
    final rack = RackState();
    rack.setPipeProgressionOffsets(
        List.generate(6, (i) => i * (b.emtOD['2.0']! + 2)),
        sizes: List.filled(6, '2"'));
    rack.assignBenderToSize(b.benderDatabase.firstWhere((bender) =>
        bender.brand == b.greenlee555ClassicBrand && bender.conduitSize == '2.0' &&
        bender.conduitType == b.ConduitType.emt));
    rack.setParallel90Direction('left');
    rack.setStubLength(80);
    rack.setLegLength(2.5);
    expect(rack.parallel90MaxLegLength, lessThan(rack.parallel90MinimumLegLength));
    expect(rack.parallel90ClearanceWarning, contains('Distance After 90'));
    rack.setLegLength(rack.parallel90MinimumLegLength);
    expect(rack.parallel90ClearanceWarning, isNull);
    expect(rack.allConduits.every((pipe) => !pipe.measureFromTail), isTrue);
  });

  test('six mixed EMT pipes retain assigned size-specific benders through MAX and selection', () {
    final rack = RackState();
    final sizes = ['2"', '2"', '2"', '1"', '1"', '1"'];
    final offsets = [0.0, 4.0095, 8.019, 11.5115, 14.487, 17.4625];
    final ideal = b.benderDatabase.firstWhere((v) => v.brand == 'Ideal' && v.conduitSize == '1.0' && v.conduitType == b.ConduitType.emt);
    final greenlee = b.benderDatabase.firstWhere((v) => v.brand == 'Greenlee 1818' && v.conduitSize == '2.0' && v.conduitType == b.ConduitType.emt);
    rack.setPipeProgressionOffsets(List.generate(6, (i) => i * 3.0), sizes: List.filled(6, '1"'));
    // Change the first pipe twice, then finish the user's three + three setup.
    rack.setPipeProgressionOffsets(offsets, sizes: sizes);
    rack.setPipeProgressionOffsets(offsets, sizes: ['1"', ...sizes.skip(1)]);
    rack.setPipeProgressionOffsets(offsets, sizes: sizes);
    void assign(int selected, b.Bender bender) {
      rack.select(selected);
      rack.assignBenderToSize(bender);
    }
    assign(3, ideal);
    assign(0, greenlee);
    rack.setIsFromBox(false);
    rack.setCalcMode(RackCalcMode.parallel90);
    rack.setParallel90Direction('left');
    rack.setStubLength(60);
    rack.setLegLength(29);
    rack.setLegLength(rack.parallel90MaxLegLength);
    for (var i = 0; i < 6; i++) {
      final p = rack.allConduits[i];
      print('P${i+1}: ${p.benderBrand}, takeup=${p.benderTakeup}, gain=${p.benderGain}, A=${RackState.inchFmt(p.markA)}, C=${RackState.inchFmt(p.ol)}');
    }
    for (var i = 0; i < 6; i++) {
      expect(rack.allConduits[i].benderTakeup, i < 3 ? 15 : 8, reason: 'P${i+1} take-up');
      final expectedA = [14.242, 18.2515, 22.261, 32.7535, 35.729, 38.7045][i];
      final expectedC = [83.097, 91.116, 99.135, 108.098, 114.049, 120.0][i];
      expect(rack.allConduits[i].markA, closeTo(expectedA, 1e-8));
      expect(rack.allConduits[i].ol, closeTo(expectedC, 1e-8));
    }
    for (var i = 5; i >= 0; i--) { rack.select(i); rack.forceRefresh(); }
    expect(rack.allConduits.last.ol, closeTo(120, 1e-8));
    expect(rack.parallel90Leg, closeTo(29.242, 1e-8));
    // Repeat a size edit after assignments, as well as before assignments.
    rack.setPipeProgressionOffsets(offsets, sizes: ['1"', ...sizes.skip(1)]);
    rack.assignBenderToSize(ideal);
    rack.assignBenderToSize(greenlee);
    expect(rack.allConduits.first.benderTakeup, 8);
    rack.setPipeProgressionOffsets(offsets, sizes: sizes);
    rack.assignBenderToSize(ideal);
    rack.assignBenderToSize(greenlee);
    expect(rack.allConduits.first.benderTakeup, 15);
    expect(rack.allConduits.last.benderTakeup, 8);
    expect(rack.allConduits.last.ol, closeTo(120, 1e-8));
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/saved_bend_result.dart';
import 'package:pipe_and_wire_clean/box_layout_mode.dart';
import 'package:pipe_and_wire_clean/rack_branches.dart';
import 'package:pipe_and_wire_clean/rack_project_file.dart';

void main() {
  RackState fivePipes() => RackState()
    ..setPipeProgressionOffsets([0, 2, 4, 6, 8], sizes: List.filled(5, '4"'));

  test('five one-foot rigid cuts use one stick; removing restores totals', () {
    final rack = fivePipes();
    addTearDown(rack.dispose);
    for (final pipe in rack.allConduits) { pipe.conduitType = BoxLayoutConduitType.grc; }
    rack.addStraightSegment(600, multiplier: 5);
    expect(rack.projectMaterialSummary.footage, 250);
    rack.addStraightSegment(12, multiplier: 5);
    expect(rack.projectMaterialSummary.cutFootage, 255);
    expect(rack.projectMaterialSummary.sticks, 26);
    expect(rack.projectMaterialSummary.footage, 260);
    expect(rack.projectMaterialSummary.couplings, 25);
    rack.removeSegment(1);
    expect(rack.projectMaterialSummary.footage, 250);
    expect(rack.projectMaterialSummary.cutFootage, 250);
    expect(rack.projectMaterialSummary.couplings, 20);
  });

  test('compatible offcuts supply short sections without buying more stock', () {
    final rack = fivePipes();
    addTearDown(rack.dispose);
    rack.addStraightSegment(108, multiplier: 5);
    rack.addStraightSegment(12, multiplier: 5);
    expect(rack.projectMaterialSummary.sticks, 5);
    expect(rack.projectMaterialSummary.cutFootage, 50);
    expect(rack.projectMaterialSummary.couplings, 5);
  });

  test('stock cannot combine incompatible material or size, including old stages', () {
    final rack = RackState()
      ..setPipeProgressionOffsets([0, 2], sizes: ['1/2"', '3/4"']);
    addTearDown(rack.dispose);
    rack.addStraightSegment(60, multiplier: 2);
    for (final pipe in rack.allConduits) { pipe.conduitType = BoxLayoutConduitType.grc; }
    rack.addStraightSegment(60, multiplier: 2);
    expect(rack.projectMaterialSummary.sticks, 4);
    expect(rack.projectMaterialSummary.cutFootage, 20);
    // Frozen straight metadata survives files even after the active type changes.
    final workspace = RackBranches(RackBranch(name: 'Main', rack: rack,
        spacing: 2, centerToCenter: true, conduitType: 'Rigid', benders: {}, strutLength: 12));
    final restored = RackProjectFile.create('Stock test', workspace).restore();
    for (final branch in restored.branches) { addTearDown(branch.rack.dispose); }
    expect(restored.materials.sticks, 4);
    expect(restored.materials.cutFootage, 20);
  });

  test('whole cuts must fit: three 70-inch cuts need three sticks, not two', () {
    final rack = RackState()..addStraightSegment(70, multiplier: 3);
    addTearDown(rack.dispose);
    expect(rack.projectMaterialSummary.sticks, 3);
    expect(rack.projectMaterialSummary.cutFootage, 17.5);
  });

  test('branch stock pools offcuts but shared upstream cuts count only once', () {
    final rack = RackState()
      ..setPipeProgressionOffsets([0, 2, 4, 6], sizes: List.filled(4, '3/4"'))
      ..addStraightSegment(108, multiplier: 4);
    addTearDown(rack.dispose);
    final work = RackBranches(RackBranch(name: 'Main', rack: rack,
        spacing: 2, centerToCenter: true, conduitType: 'EMT', benders: {}, strutLength: 12));
    final child = work.split(from: 0, name: 'Child', selected: [2, 3],
        spacing: 2, centerToCenter: true, conduitType: 'EMT', benders: {}, strutLength: 12);
    addTearDown(child.rack.dispose);
    rack.addStraightSegment(12, multiplier: 2);
    child.rack.addStraightSegment(12, multiplier: 2);
    expect(work.materials.sticks, 4);
    expect(work.materials.cutFootage, 40);
    expect(work.materials.couplings, 4);
  });

  test('legacy straight files infer compatible stock by retained pipe identity', () {
    final rack = fivePipes()
      ..addStraightSegment(108, multiplier: 5)
      ..addStraightSegment(12, multiplier: 5);
    addTearDown(rack.dispose);
    final ids = <Object, int>{};
    final json = rack.toProjectJson((id) => ids.putIfAbsent(id, () => ids.length));
    for (final stage in json['stages'] as List) {
      (stage as Map).remove('stockKeys');
    }
    final restored = RackState.fromProjectJson(json.cast<String, dynamic>());
    addTearDown(restored.dispose);
    expect(restored.projectMaterialSummary.sticks, 5);
    expect(restored.projectMaterialSummary.cutFootage, 50);
  });

  test('riser and panel cuts share stock without erasing their physical joins', () {
    final rack = RackState();
    addTearDown(rack.dispose);
    final saved = SavedBendResult(mode: 'parallel90', progression: [],
        inputs: {}, settings: {}, panelStraightCuts: [20], pipes: [
      const SavedPipeResult(size: '0.5', conduitType: 'emt', markA: 10,
          markB: 0, markC: 80, markD: 0, angle: 90,
          measureFromTail: false, bender: null, gain: 0, takeup: 0, clr: 0, od: 0),
    ]);
    rack.addBendSegment('90', 90, 100, savedResult: saved, riserCuts: [20]);
    expect(rack.projectMaterialSummary.sticks, 1);
    expect(rack.projectMaterialSummary.cutFootage, 10);
    expect(rack.projectMaterialSummary.couplings, 2);
  });

  test('separate stages join each pipe; pull box terminates all three paths', () {
    final rack = RackState();
    rack.addBendSegment('Rolling Offset', 60, 110, multiplier: 3);
    rack.addBendSegment('Rolling Offset', 60, 110, multiplier: 3);
    rack.addBendSegment('90', 90, 80, multiplier: 3);
    expect(rack.projectMaterialSummary.sticks, 9);
    expect(rack.projectMaterialSummary.couplings, 6);
    rack.addFittingSegment('Pull Box', 0);
    rack.addBendSegment('90', 90, 80, multiplier: 3);
    expect(rack.projectMaterialSummary.sticks, 12);
    expect(rack.projectMaterialSummary.couplings, 6);
    expect(rack.projectMaterialSummary.fittings, 1);
    rack.addStraightSegment(240, multiplier: 3);
    expect(rack.projectMaterialSummary.sticks, 18);
    expect(rack.projectMaterialSummary.couplings, 12);
  });

  test('uses each saved cut, not stage distance, with exact-stock tolerance', () {
    final rack = RackState();
    final saved = SavedBendResult(mode: 'parallel90', progression: [],
      inputs: {}, settings: {}, pipes: [
        for (final cut in [119.0, 120.0000001, 121.0])
          SavedPipeResult(size: '0.5', conduitType: 'emt', markA: 10,
            markB: 20, markC: cut, markD: 0, angle: 90,
            measureFromTail: false, bender: null, gain: 0, takeup: 0,
            clr: 0, od: 0),
      ]);
    rack.addBendSegment('90', 90, 200, multiplier: 3, savedResult: saved);
    expect(rack.projectMaterialSummary.sticks, 3);
    expect(rack.projectMaterialSummary.couplings, 1);
    expect(rack.projectMaterialSummary.footage, 30);
  });
}

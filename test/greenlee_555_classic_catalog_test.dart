import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/saved_bend_result.dart';

void main() {
  final fixture = jsonDecode(File('test/fixtures/greenlee_555c_rev14_takeups.json')
      .readAsStringSync()) as Map<String, dynamic>;
  final sizes = List<String>.from(fixture['sizes'] as List);
  for (final type in [b.ConduitType.emt, b.ConduitType.rigid]) {
    final expected = fixture[type.name] as List;
    final radii = fixture['${type.name}Clr'] as List;
    for (var i = 0; i < sizes.length; i++) {
      test('Classic ${type.name} ${sizes[i]} uses Rev 14 p15 hook deduct', () {
        final matches = b.matchingBenderModels(brand: b.greenlee555ClassicBrand,
            conduitSize: sizes[i], conduitType: type);
        expect(matches, hasLength(1));
        final model = matches.single;
        expect(model.model, '555C');
        expect(model.deduct, expected[i]);
        expect(model.clr, radii[i], reason: fixture['radiusTable'] as String);
        expect(b.minimum90MarkFromEnd(brand: model.brand, size: model.conduitSize,
            conduitType: type), fixture['minimumStubBeyondDeduct']);
        final rack = RackState();
        addTearDown(rack.dispose);
        rack.setPipeProgressionOffsets([0, 3, 6, 9], sizes: List.filled(4, sizes[i]));
        rack.setConduitType(type == b.ConduitType.rigid ? 'RMC' : 'EMT');
        rack.assignBenderToSize(model);
        rack.setStubLength(60);
        rack.setLegLength(60);
        expect(rack.allConduits.map((p) => p.benderTakeup), everyElement(expected[i]));
        expect(rack.allConduits.first.markA, 60 - (expected[i] as num));
        final rows = b.getBenderPickerRows(conduitSize: sizes[i], conduitType: type);
        expect(rows.where((row) => row['name'] == b.greenlee555ClassicBrand), hasLength(1));
        expect(rows.any((row) => row['name'] == 'Greenlee 555'), isFalse);
      });
    }
  }

  test('Classic is an electric bender with half-inch through two-inch capacity', () {
    final entries = b.benderDatabase.where((v) => v.brand == b.greenlee555ClassicBrand);
    expect(entries, hasLength(12));
    expect(entries.map((v) => v.conduitSize).toSet(), sizes.toSet());
    expect(b.electricBenderBrands, contains(b.greenlee555ClassicBrand));
    expect(b.getFilteredPipeSizes(b.greenlee555ClassicBrand).keys, sizes);
  });

  test('every Classic gain agrees with nominal quarter-circle geometry', () {
    for (final model in b.benderDatabase.where((v) => v.brand == b.greenlee555ClassicBrand)) {
      final od = (model.conduitType == b.ConduitType.emt ? b.emtOD : b.grcOD)[model.conduitSize]!;
      // Two straight tangent legs of 20 and 30 inches and a quarter-circle.
      // Requested legs are outside/back-of-90 dimensions, hence OD/2 each.
      final outsideLegA = 20 + model.clr + od / 2;
      final outsideLegB = 30 + model.clr + od / 2;
      final developed = 20 + 30 + math.pi * model.clr / 2;
      final gain = outsideLegA + outsideLegB - developed;
      expect(model.gain, closeTo(gain, .0005),
          reason: '${model.conduitType.name} ${model.conduitSize}');
      expect(b.calculateGain90(model.clr, od), closeTo(gain, 1e-12));
    }
  });

  test('legacy generic 555 saved results keep their captured take-up and marks', () {
    final rack = RackState();
    addTearDown(rack.dispose);
    rack.setPipeProgressionOffsets([0, 4], sizes: ['2"', '2"']);
    const legacy = b.Bender(brand: 'Greenlee 555', model: '', conduitSize: '2.0',
        conduitType: b.ConduitType.emt, deduct: 13.375, clr: 9.25, gain: 6.176);
    rack.assignBenderToSize(legacy);
    rack.setStubLength(60);
    rack.setLegLength(30);
    final original = rack.captureResult({'view': 'parallel90'});
    final saved = SavedBendResult.fromJson(jsonDecode(jsonEncode(original.toJson())));
    final classic = b.matchingBenderModels(brand: b.greenlee555ClassicBrand,
        conduitSize: '2.0', conduitType: b.ConduitType.emt).single;
    rack.assignBenderToSize(classic);
    final reopened = RackState.fromSavedResult(saved);
    addTearDown(reopened.dispose);
    expect(reopened.current.benderBrand, 'Greenlee 555');
    expect(reopened.current.benderTakeup, 13.375);
    expect(reopened.current.markA, original.pipes.first.markA);
    expect(reopened.current.ol, original.pipes.first.markC);
    expect(rack.current.benderTakeup, 15.375);
    expect(rack.current.markA, isNot(original.pipes.first.markA));
  });
}

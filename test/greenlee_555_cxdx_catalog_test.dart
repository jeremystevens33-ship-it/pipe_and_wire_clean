import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:pipe_and_wire_clean/bender_picker_dialog.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/saved_bend_result.dart';

void main() {
  final source = jsonDecode(File('test/fixtures/greenlee_555_cxdx_shoes.json')
      .readAsStringSync()) as Map<String, dynamic>;
  final sizes = List<String>.from(source['sizes'] as List);
  for (final brand in [b.greenlee555CxDxSingleBrand, b.greenlee555CxDxComboBrand]) {
    testWidgets('$brand can be selected on a narrow phone', (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      String? selected;
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(
        builder: (context) => TextButton(onPressed: () => showDialog<void>(
          context: context, builder: (_) => BenderPickerDialog(
            allBrands: b.getBenderPickerRows(conduitSize: '2.0',
                conduitType: b.ConduitType.emt),
            onSelected: (value) => selected = value,
          )), child: const Text('Pick')),
      ))));
      await tester.tap(find.text('Pick'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(brand));
      await tester.pumpAndSettle();
      await tester.tap(find.text(brand));
      await tester.pumpAndSettle();
      expect(selected, brand);
      expect(tester.takeException(), isNull);
    });
  }
  for (final brand in [b.greenlee555CxDxSingleBrand, b.greenlee555CxDxComboBrand]) {
    for (final type in [b.ConduitType.emt, b.ConduitType.rigid]) {
      for (var i = 0; i < sizes.length; i++) {
        test('$brand ${type.name} ${sizes[i]} uses its documented shoe table', () {
          final model = b.matchingBenderModels(brand: brand,
              conduitSize: sizes[i], conduitType: type).single;
          final deduct = (source[type.name] as List)[i] as num;
          expect(model.deduct, deduct);
          expect(model.clr, (source['${type.name}Clr'] as List)[i]);
          final od = (type == b.ConduitType.emt ? b.emtOD : b.grcOD)[sizes[i]]!;
          expect(model.gain, closeTo((2 - math.pi / 2) * model.clr + od, .0005));
          expect(b.minimum90MarkFromEnd(brand: brand, size: sizes[i],
              conduitType: type), source['minimumMarkFromEnd']);
          final rack = RackState();
          addTearDown(rack.dispose);
          rack.setPipeProgressionOffsets([0, 4, 8, 12], sizes: List.filled(4, sizes[i]));
          rack.setConduitType(type == b.ConduitType.emt ? 'EMT' : 'RMC');
          rack.assignBenderToSize(model);
          rack.setStubLength(60);
          rack.setLegLength(60);
          expect(rack.allConduits.map((p) => p.benderTakeup), everyElement(deduct));
          expect(rack.current.markA, 60 - deduct);
          final original = rack.captureResult({'view': 'parallel90'});
          final saved = SavedBendResult.fromJson(jsonDecode(jsonEncode(original.toJson())));
          final reopened = RackState.fromSavedResult(saved);
          addTearDown(reopened.dispose);
          expect(reopened.current.benderBrand, brand);
          expect(reopened.current.benderTakeup, deduct);
          expect(reopened.current.markA, rack.current.markA);
          expect(b.getBenderPickerRows(conduitSize: sizes[i], conduitType: type)
              .where((row) => row['name'] == brand), hasLength(1));
        });
      }
    }
    test('$brand is electric and limited to supported EMT/RMC sizes', () {
      expect(b.electricBenderBrands, contains(brand));
      expect(b.benderDatabase.where((v) => v.brand == brand), hasLength(12));
      expect(b.getFilteredPipeSizes(brand).keys, sizes);
      expect(b.matchingBenderModels(brand: brand, conduitSize: '2.5',
          conduitType: b.ConduitType.emt), isEmpty);
      expect(b.matchingBenderModels(brand: brand, conduitSize: '2.0',
          conduitType: b.ConduitType.pvc), isEmpty);
    });
  }

  test('changing Classic to CX/DX replaces take-up rather than retaining Classic', () {
    final rack = RackState();
    addTearDown(rack.dispose);
    rack.setPipeProgressionOffsets([0, 4], sizes: ['2.0', '2.0']);
    rack.setStubLength(60);
    rack.setLegLength(60);
    for (final entry in [
      (b.greenlee555ClassicBrand, 15.375),
      (b.greenlee555CxDxSingleBrand, 16.375),
      (b.greenlee555CxDxComboBrand, 16.375),
      (b.greenlee555ClassicBrand, 15.375),
    ]) {
      rack.assignBenderToSize(b.matchingBenderModels(brand: entry.$1,
          conduitSize: '2.0', conduitType: b.ConduitType.emt).single);
      expect(rack.allConduits.map((p) => p.benderTakeup), everyElement(entry.$2));
      expect(rack.current.markA, 60 - entry.$2);
    }
  });
}

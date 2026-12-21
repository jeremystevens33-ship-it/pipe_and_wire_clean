import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;
import 'package:pipe_and_wire_clean/bender_fit.dart' as fit;
import 'package:pipe_and_wire_clean/bender_picker_dialog.dart';
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/saved_bend_result.dart';
import 'package:pipe_and_wire_clean/kick_90.dart';
import 'package:pipe_and_wire_clean/back_to_back_90_2.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final source = jsonDecode(File('test/fixtures/greenlee_881_im981_rev20.json').readAsStringSync()) as Map;
  final sizes = List<String>.from(source['sizes']);
  final angles = List<num>.from(source['offsetAngles']);
  for (final rigid in [false, true]) {
    for (final kick in [false, true]) {
      testWidgets('881CT ${kick ? 'Kick' : 'Back-to-Back'} ${rigid ? 'rigid' : 'EMT'} loads corrected shoe', (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(430, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(MaterialApp(home: kick
          ? const Kick90Screen() : const BackToBack90ScreenV2()));
        Future<void> tap(String text) async {
          final target = find.text(text).last;
          await tester.ensureVisible(target);
          await tester.pump();
          await tester.tap(target);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
        }
        if (rigid) await tap('Rigid');
        await tap('Select Pipe Size');
        await tap('3"');
        await tap('Select Bender Brand');
        expect(find.text('Greenlee 881'), findsNothing);
        await tap(b.greenlee881CtOneShotBrand);
        final dynamic state = tester.state(find.byType(kick ? Kick90Screen : BackToBack90ScreenV2));
        expect(RackState.parseInches(state.radiusCtrl.text), 16);
        expect(RackState.parseInches(state.takeUpCtrl.text), rigid ? 24.25 : 24);
        if (kick) {
          state.stubCtrl.text = '40';
          state.kickCtrl.text = '12';
          state.angleCtrl.text = '30';
          state.legCtrl.text = '60';
        } else {
          state.stub1Ctrl.text = '40';
          state.stub2Ctrl.text = '40';
          state.backToBackDistanceCtrl.text = '30';
        }
        await tester.pump();
        state.calculate();
        await tester.pump();
        final expectedCut = kick
          ? b.calculateKick90CutLength(stub: 40, leg: 60, kickHeight: 12,
              angleDeg: 30, gain90: 10.367)
          : 110 - 2 * 10.367;
        expect(RackState.parseInches(state.markCOut), closeTo(expectedCut, 1 / 32));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 4));
      });
    }
  }
  for (final type in [b.ConduitType.emt, b.ConduitType.rigid]) {
    final expected = source[type.name] as Map;
    for (var i = 0; i < sizes.length; i++) {
      final model = b.matchingBenderModels(brand: b.greenlee881CtOneShotBrand,
        conduitSize: sizes[i], conduitType: type).single;
      test('881CT ${type.name} ${sizes[i]} matches its one-shot shoe and Table 2', () {
        expect(model.model, '881CT / ${(source['groups'] as List)[i]}');
        expect(model.clr, source['clr'][i]);
        expect(model.deduct, expected['deduct'][i]);
        expect(model.gain, source['calculatedGain'][i]);
        final od = (type == b.ConduitType.emt ? b.emtOD : b.grcOD)[sizes[i]]!;
        expect(model.gain, closeTo((2 - math.pi / 2) * model.clr + od, .0005));
        final shoe = b.hydraulicShoeSetup(model.brand, sizes[i])!;
        expect(shoe.group, source['groups'][i]);
        expect(shoe.calculationsSupported, isTrue);
        expect(shoe.clr, model.clr);
        expect(fit.minimumBenderStub(model), expected['minimumStub'][i]);
        expect(fit.minimumBenderMarkFromEnd(model), expected['minimumMark'][i]);
        expect(b.minimum90MarkFromEnd(brand: model.brand, size: sizes[i],
            conduitType: type), expected['minimumMark'][i]);
        final rack = RackState();
        addTearDown(rack.dispose);
        rack.setPipeProgressionOffsets([0, 6, 12, 18], sizes: List.filled(4, sizes[i]));
        rack.setConduitType(type == b.ConduitType.emt ? 'EMT' : 'RMC');
        rack.assignBenderToSize(model);
        rack.setStubLength(60);
        rack.setLegLength(60);
        expect(rack.allConduits.map((p) => p.benderCLR), everyElement(model.clr));
        expect(rack.current.markA, 60 - model.deduct);
        expect(rack.current.ol, closeTo(120 - model.gain, 1e-9));
        final saved = SavedBendResult.fromJson(jsonDecode(jsonEncode(rack.captureResult({}).toJson())));
        final restored = RackState.fromSavedResult(saved);
        addTearDown(restored.dispose);
        expect(restored.current.benderBrand, b.greenlee881CtOneShotBrand);
        expect(restored.current.benderCLR, model.clr);
        expect(restored.current.ol, rack.current.ol);
        expect(saved.settings['benderFitWarning'], contains('A 10-foot stick provides 120'));
        expect(rack.allConduits.any((pipe) => pipe.ol > 120), isTrue);
      });
      test('881CT ${type.name} ${sizes[i]} stub and mark boundaries', () {
        final minStub = (expected['minimumStub'][i] as num).toDouble();
        final minMark = (expected['minimumMark'][i] as num).toDouble();
        for (final delta in [-1 / 16, 0.0, 1 / 16]) {
          final issues = fit.check90BenderFit(bender: model, stub: minStub + delta,
            otherLeg: 60, pipeOD: b.grcOD[sizes[i]]!);
          expect(issues.any((v) => v.code == 'stubMinimum'), delta < 0);
          expect(issues.any((v) => v.code == 'saddleMarkMinimum'), delta < 0);
          expect(issues.any((v) => v.code == 'stubUnknown'), isFalse);
          expect(minStub + delta - model.deduct < minMark - 1e-8, delta < 0);
        }
        // A changed deduct must not bypass the independent saddle-mark check.
        final changed = b.Bender(brand: model.brand, model: model.model,
          conduitSize: model.conduitSize, conduitType: type, clr: model.clr,
          gain: model.gain, deduct: model.deduct + 1);
        final issues = fit.check90BenderFit(bender: changed, stub: minStub,
          otherLeg: 60, pipeOD: b.grcOD[sizes[i]]!);
        expect(issues.any((v) => v.code == 'stubMinimum'), isFalse);
        expect(issues.any((v) => v.code == 'saddleMarkMinimum'), isTrue);
      });
      test('881CT ${type.name} ${sizes[i]} offset boundaries and unknown angles', () {
        for (var a = 0; a < angles.length; a++) {
          final minimum = (expected['minimumOffsetHeight'][i][a] as num).toDouble();
          final angle = angles[a].toDouble();
          expect(fit.minimumBenderOffsetHeight(model, angle), minimum);
          for (final delta in [-.000001, 0.0, .000001]) {
            final findings = fit.checkOffsetBenderFit(bender: model, height: minimum + delta, angle: angle);
            expect(findings.any((v) => v.code == 'offsetMinimum'), delta < 0);
          }
        }
        expect(fit.minimumBenderOffsetHeight(model, 10), isNull);
        expect(fit.checkOffsetBenderFit(bender: model, height: 30, angle: 10).single.code, 'offsetUnknown');
      });
    }
  }
  test('legacy generic saved CLR and marks stay captured after selecting corrected shoe', () {
    final rack = RackState();
    addTearDown(rack.dispose);
    rack.setPipeProgressionOffsets([0], sizes: ['3"']);
    const legacy = b.Bender(brand: 'Greenlee 881', model: '', conduitSize: '3.0',
      conduitType: b.ConduitType.emt, clr: 15, deduct: 24, gain: 9.938);
    rack.assignBenderToSize(legacy);
    rack.setStubLength(60);
    rack.setLegLength(60);
    final saved = SavedBendResult.fromJson(jsonDecode(jsonEncode(rack.captureResult({}).toJson())));
    rack.assignBenderToSize(b.matchingBenderModels(brand: b.greenlee881CtOneShotBrand,
      conduitSize: '3.0', conduitType: b.ConduitType.emt).single);
    expect(rack.current.benderCLR, 16);
    final restored = RackState.fromSavedResult(saved);
    addTearDown(restored.dispose);
    expect(restored.current.benderBrand, 'Greenlee 881');
    expect(restored.current.benderCLR, 15);
    expect(restored.current.ol, closeTo(110.062, 1e-9));
    expect(rack.current.ol, closeTo(109.633, 1e-9));
  });
  test('hydraulic selection has exact capacity and separates reference-only two-shot shoes', () {
    expect(b.hydraulicBenderBrands, contains(b.greenlee881CtOneShotBrand));
    expect(b.getFilteredPipeSizes(b.greenlee881CtOneShotBrand).keys, sizes);
    expect(b.benderDatabase.where((v) => v.brand == b.greenlee881CtOneShotBrand), hasLength(8));
    expect(b.benderDatabase.where((v) => v.brand == 'Greenlee 881' || v.brand == b.greenlee881TwoShotBrand), isEmpty);
    for (var i = 0; i < sizes.length; i++) {
      final rows = b.getBenderPickerRows(conduitSize: sizes[i], conduitType: b.ConduitType.emt);
      expect(rows.where((v) => v['name'] == b.greenlee881CtOneShotBrand), hasLength(1));
      expect(rows.where((v) => v['type'] == 'setup_info'), hasLength(i >= 2 ? 1 : 0));
    }
    final twoShot = source['twoShot'] as Map;
    for (var i = 0; i < 2; i++) {
      final shoe = b.hydraulicShoeSetup(b.greenlee881TwoShotBrand, twoShot['sizes'][i])!;
      expect(shoe.group, twoShot['groups'][i]);
      expect(shoe.clr, twoShot['clr'][i]);
      expect(shoe.secondShotSpacing, twoShot['secondShotSpacing'][i]);
      expect(shoe.calculationsSupported, isFalse);
    }
    expect(b.getBenderPickerRows(conduitSize: '4.0', conduitType: b.ConduitType.pvc)
      .any((v) => v['name'] == b.greenlee881CtOneShotBrand || v['type'] == 'setup_info'), isFalse);
  });
  testWidgets('small-phone selector opens two-shot details without selecting wrong calculation', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    String? selected;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(
      builder: (context) => TextButton(
        onPressed: () => showDialog<void>(context: context,
          builder: (_) => BenderPickerDialog(
            allBrands: b.getBenderPickerRows(conduitSize: '4.0', conduitType: b.ConduitType.rigid),
            onSelected: (value) => selected = value,
          )),
        child: const Text('Pick'),
      ),
    ))));
    await tester.tap(find.text('Pick'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('${b.greenlee881TwoShotBrand} • Details'));
    await tester.pumpAndSettle();
    expect(selected, isNull);
    expect(find.textContaining('27557'), findsOneWidget);
    expect(find.textContaining('not available yet'), findsOneWidget);
    await tester.tap(find.text('CLOSE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(b.greenlee881CtOneShotBrand));
    await tester.pumpAndSettle();
    expect(selected, b.greenlee881CtOneShotBrand);
    expect(tester.takeException(), isNull);
  });
}

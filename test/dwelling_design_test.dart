import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/dwelling_design_math.dart';
import 'package:pipe_and_wire_clean/dwelling_design_panel.dart';
import 'package:pipe_and_wire_clean/dwelling_neutral_math.dart';
import 'package:pipe_and_wire_clean/dwelling_neutral_review.dart';

void main() {
  DwellingDesign2023 calculate(double va,
          [DwellingDesignOptions o = const DwellingDesignOptions()]) =>
      DwellingDesign2023(demandVa: va, options: o);
  test(
      '125 A baseline and optional dwelling allowance keep neutral conservative',
      () {
    final full = calculate(27000);
    expect(full.mainAmps, 125);
    expect(full.hot.size, '1 AWG');
    expect(full.neutralWire.size, '1 AWG');
    expect(full.gecCopper.size, '6 AWG');
    expect(full.feederEgcCopper.size, '6 AWG');
    final dwelling =
        calculate(27000, const DwellingDesignOptions(dwellingAllowance: true));
    expect(dwelling.hot.size, '2 AWG');
    expect(dwelling.neutralWire.size, '1 AWG');
    final aluminum = calculate(
        27000,
        const DwellingDesignOptions(
            dwellingAllowance: true, material: DwellingWireMaterial.aluminum));
    expect(aluminum.hot.size, '1/0 AWG');
    expect(aluminum.neutralWire.size, '2/0 AWG');
    expect(aluminum.gecCopper.size, '8 AWG');
  });
  test(
      'worked example selects main, phase, calculated neutral and separate grounds',
      () {
    final d = calculate(
        38809.75,
        const DwellingDesignOptions(
            dwellingAllowance: true, neutralCurrent: '95.46'));
    expect(d.mainAmps, 175);
    expect(d.hot.size, '1/0 AWG');
    expect(d.neutralWire.size, '3 AWG');
    expect(d.neutralMinimum.size, '6 AWG');
    expect(d.gecCopper.size, '6 AWG');
  });
  test('whole-dwelling conductor allowance matches rating table through 400 A',
      () {
    const copper = [
      '4 AWG',
      '3 AWG',
      '2 AWG',
      '1 AWG',
      '1/0 AWG',
      '2/0 AWG',
      '3/0 AWG',
      '4/0 AWG',
      '250 kcmil',
      '350 kcmil',
      '400 kcmil'
    ];
    const aluminum = [
      '2 AWG',
      '1 AWG',
      '1/0 AWG',
      '2/0 AWG',
      '3/0 AWG',
      '4/0 AWG',
      '250 kcmil',
      '300 kcmil',
      '350 kcmil',
      '500 kcmil',
      '600 kcmil'
    ];
    for (var i = 0; i < dwellingMainRatings.length; i++) {
      for (final material in DwellingWireMaterial.values) {
        final d = calculate(
            20000,
            DwellingDesignOptions(
                mainOverride: dwellingMainRatings[i],
                dwellingAllowance: true,
                material: material));
        expect(d.hot.size,
            material == DwellingWireMaterial.copper ? copper[i] : aluminum[i]);
      }
    }
  });
  test('neutral bonding floors differ for service and feeder', () {
    const o =
        DwellingDesignOptions(dwellingAllowance: true, neutralCurrent: '1');
    expect(calculate(27000, o).neutralWire.size, '8 AWG');
    expect(
        calculate(27000, o.copyWith(path: DwellingWirePath.feeder))
            .neutralWire
            .size,
        '6 AWG');
    expect(calculate(90000, o).neutralMinimum.size, '1/0 AWG');
    expect(
        calculate(90000, o.copyWith(path: DwellingWirePath.feeder))
            .neutralMinimum
            .size,
        '3 AWG');
  });
  test('electrode-only limits never enlarge an already smaller table conductor',
      () {
    const o = DwellingDesignOptions(dwellingAllowance: true, mainOverride: 200);
    expect(calculate(27000, o).gecCopper.size, '4 AWG');
    expect(
        calculate(27000, o.copyWith(electrode: DwellingElectrode.rodsOnly))
            .gecCopper
            .size,
        '6 AWG');
    expect(
        calculate(27000, o.copyWith(electrode: DwellingElectrode.concreteOnly))
            .gecCopper
            .size,
        '4 AWG');
    expect(
        calculate(
                27000,
                o.copyWith(
                    mainOverride: 125, electrode: DwellingElectrode.rodsOnly))
            .gecCopper
            .size,
        '8 AWG');
    expect(calculate(90000, o.copyWith(mainOverride: 400)).gecCopper.size,
        '1/0 AWG');
  });
  test('leg loading raises main; invalid or undersized selections are rejected',
      () {
    const o = DwellingDesignOptions(highestLeg: '160');
    expect(calculate(27000, o).mainAmps, 175);
    expect(() => calculate(27000, o.copyWith(mainOverride: 150)),
        throwsArgumentError);
    expect(() => calculate(27000, o.copyWith(neutralCurrent: '170')),
        throwsArgumentError);
    expect(() => calculate(27000, o.copyWith(highestLeg: '100')),
        throwsArgumentError);
    for (final text in ['0', '-1', 'NaN', 'Infinity', 'abc']) {
      expect(() => calculate(27000, o.copyWith(neutralCurrent: text)),
          throwsArgumentError);
    }
    expect(() => calculate(100000), throwsArgumentError);
  });
  test('design choices round trip without losing reduced-neutral provenance',
      () {
    const o = DwellingDesignOptions(
        calculateNeutral: true,
        material: DwellingWireMaterial.aluminum,
        path: DwellingWirePath.feeder,
        dwellingAllowance: true,
        electrode: DwellingElectrode.rodsOnly,
        mainOverride: 200,
        highestLeg: '160',
        neutralCurrent: '90');
    expect(DwellingDesignOptions.fromJson(o.toJson()).toJson(), o.toJson());
  });
  testWidgets('sizing cards and dropdowns fit a phone with enlarged text',
      (tester) async {
    final neutral = DwellingNeutral2023(loads: const [
      DwellingNeutralLoad(
          key: 'general',
          label: 'General circuits',
          va: 27000,
          allowDistributed: true)
    ], connections: const {
      'general': NeutralConnection.distributed
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(),
        home: MediaQuery(
            data: const MediaQueryData(
                size: Size(390, 844), textScaler: TextScaler.linear(1.3)),
            child: Scaffold(
                body: SingleChildScrollView(
                    child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: DwellingDesignPanel(
                            demandVa: 27000,
                            neutral: neutral,
                            neutralReview: DwellingNeutralReview(
                                result: neutral,
                                onChanged: (key, connection) {}),
                            options: const DwellingDesignOptions(),
                            loadReviewed: true,
                            confirmed: false,
                            assumed: false,
                            onChanged: (_) {},
                            onConfirm: (_) {})))))));
    await tester.pumpAndSettle();
    expect(find.text('PROPOSED MAIN BREAKER'), findsOneWidget);
    expect(find.text('125 A'), findsOneWidget);
    await tester.ensureVisible(find.text('Sizing options'));
    await tester.tap(find.text('Sizing options'));
    await tester.pumpAndSettle();
    expect(find.text('Conductors being sized'), findsNothing);
    expect(find.text('Calculated neutral (A)'), findsNothing);
    await tester
        .ensureVisible(find.text('Sizing conditions & wire explanations'));
    await tester.tap(find.text('Sizing conditions & wire explanations'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

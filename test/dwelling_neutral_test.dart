import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:pipe_and_wire_clean/dwelling_neutral_math.dart';
import 'package:pipe_and_wire_clean/dwelling_hvac_math.dart';
import 'package:pipe_and_wire_clean/dwelling_design_math.dart';
import 'package:pipe_and_wire_clean/dwelling_neutral_review.dart';

void main() {
  testWidgets('neutral connection menu fits a phone with enlarged text',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final n = DwellingNeutral2023(loads: const [
      DwellingNeutralLoad(
          key: 'general',
          label: 'General lighting, small-appliance & laundry circuits',
          va: 5100,
          allowDistributed: true),
      DwellingNeutralLoad(
          key: 'range',
          label: 'Ranges, ovens & cooktops',
          va: 8000,
          sharedNeutralVa: 5600)
    ], connections: const {});
    await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(),
        home: MediaQuery(
            data: const MediaQueryData(
                size: Size(390, 844), textScaler: TextScaler.linear(1.3)),
            child: Scaffold(
                body: SingleChildScrollView(
                    child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: DwellingNeutralReview(
                            result: n, onChanged: (key, connection) {})))))));
    await tester.pumpAndSettle();
    final field = find.byType(DropdownButtonFormField<NeutralConnection>).first;
    await tester.ensureVisible(field);
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.tap(find.text(NeutralConnection.distributed.label).last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  test(
      '120 V load is divided by 120, not by 240; 240 V only carries no neutral',
      () {
    const loads = [
      DwellingNeutralLoad(key: 'dishwasher', label: 'Dishwasher', va: 1200),
      DwellingNeutralLoad(key: 'heater', label: 'Water heater', va: 4800)
    ];
    final n = DwellingNeutral2023(loads: loads, connections: const {
      'dishwasher': NeutralConnection.line1,
      'heater': NeutralConnection.lineToLine
    });
    expect(n.amps, 10);
    expect(n.highestLineAmps, 30);
    expect(n.line2NeutralVa, 0);
    expect(n.pending, 0);
  });
  test('equal line demands are not subtracted to produce a zero neutral', () {
    final n = DwellingNeutral2023(loads: const [
      DwellingNeutralLoad(key: 'one', label: 'One', va: 1200),
      DwellingNeutralLoad(key: 'two', label: 'Two', va: 1200)
    ], connections: const {
      'one': NeutralConnection.line1,
      'two': NeutralConnection.line2
    });
    expect(n.amps, 10);
  });
  test('unknown connections are conservative and cannot look reviewed', () {
    final n = DwellingNeutral2023(loads: const [
      DwellingNeutralLoad(key: 'load', label: 'Load', va: 1200)
    ], connections: const {});
    expect(n.pending, 1);
    expect(n.amps, 10);
    expect(n.line1NeutralVa, 1200);
    expect(n.line2NeutralVa, 1200);
  });
  test(
      'supported cooking and dryer demand is reduced once, after category tables',
      () {
    final n = DwellingNeutral2023(loads: const [
      DwellingNeutralLoad(
          key: 'range', label: 'Range demand', va: 8000, sharedNeutralVa: 5600),
      DwellingNeutralLoad(
          key: 'dryer', label: 'Dryer demand', va: 5000, sharedNeutralVa: 3500)
    ], connections: const {
      'range': NeutralConnection.cookingDryer,
      'dryer': NeutralConnection.cookingDryer
    });
    expect(n.amps, closeTo(9100 / 240, 1e-10));
    expect(n.highestLineAmps, closeTo(13000 / 240, 1e-10));
  });
  test(
      'neutral checks its own governing HVAC mode, including shared loads once',
      () {
    final n = DwellingNeutral2023(loads: const [
      DwellingNeutralLoad(
          key: 'heat', label: 'Heat', va: 2400, use: HvacUse.heating),
      DwellingNeutralLoad(
          key: 'cool', label: 'Cool', va: 9600, use: HvacUse.cooling),
      DwellingNeutralLoad(key: 'fan', label: 'Fan', va: 120, use: HvacUse.both)
    ], connections: const {
      'heat': NeutralConnection.line1,
      'cool': NeutralConnection.lineToLine,
      'fan': NeutralConnection.line1
    }, noncoincident: true);
    expect(n.amps, 21); // heating controls neutral despite larger cooling VA
    expect(n.highestLineAmps, 41); // cooling controls highest line current
  });
  test(
      '120 V motor increment is added once and 240 V motor does not load neutral',
      () {
    const loads = [
      DwellingNeutralLoad(key: 'pump', label: 'Pump', va: 1200),
      DwellingNeutralLoad(key: 'ac', label: 'A/C', va: 9600)
    ];
    final n = DwellingNeutral2023(
        loads: loads,
        connections: const {
          'pump': NeutralConnection.line2,
          'ac': NeutralConnection.lineToLine
        },
        motors: const [
          DwellingNeutralMotor(
              sourceKey: 'pump', va: 1200, volts: 120, use: HvacUse.both),
          DwellingNeutralMotor(
              sourceKey: 'ac', va: 9600, volts: 240, use: HvacUse.both)
        ],
        combinedExtraVa: 2400);
    expect(n.amps, 12.5); // 1200 base + 300 motor allowance, /120
    expect(n.highestLineAmps, 60);
  });
  test('mixed-voltage motor neutral is kept conservatively unless 240 V only',
      () {
    final n = DwellingNeutral2023(loads: const [
      DwellingNeutralLoad(
          key: 'dryer', label: 'Dryer', va: 5000, sharedNeutralVa: 3500)
    ], connections: const {
      'dryer': NeutralConnection.cookingDryer
    }, motors: const [
      DwellingNeutralMotor(
          sourceKey: 'dryer', va: 240, volts: 120, use: HvacUse.both)
    ], combinedExtraVa: 60);
    expect(n.amps, closeTo((1750 + 60) / 120, 1e-10));
  });
  test(
      'textbook category totals match with explicitly equal 120 V distribution',
      () {
    // The book supplies category VA rather than a physical circuit schedule.
    // Represent its equal distribution explicitly; do not infer it for a single
    // 120 V appliance in the actual UI.
    final n = DwellingNeutral2023(loads: const [
      DwellingNeutralLoad(
          key: 'general',
          label: 'General',
          va: 7278.75,
          allowDistributed: true),
      DwellingNeutralLoad(
          key: 'fixedL1', label: 'Fixed group line 1', va: 3265.5),
      DwellingNeutralLoad(
          key: 'fixedL2', label: 'Fixed group line 2', va: 3265.5),
      DwellingNeutralLoad(
          key: 'dryer', label: 'Dryer', va: 5000, sharedNeutralVa: 3500),
      DwellingNeutralLoad(
          key: 'range', label: 'Range', va: 8000, sharedNeutralVa: 5600),
      DwellingNeutralLoad(
          key: 'heat', label: 'Heat', va: 3500, use: HvacUse.heating),
      DwellingNeutralLoad(
          key: 'ac', label: 'A/C', va: 9600, use: HvacUse.cooling)
    ], connections: const {
      'general': NeutralConnection.distributed,
      'fixedL1': NeutralConnection.line1,
      'fixedL2': NeutralConnection.line2,
      'dryer': NeutralConnection.cookingDryer,
      'range': NeutralConnection.cookingDryer,
      'heat': NeutralConnection.lineToLine,
      'ac': NeutralConnection.lineToLine
    }, motors: const [
      DwellingNeutralMotor(
          sourceKey: 'ac', va: 9600, volts: 240, use: HvacUse.cooling)
    ], noncoincident: true, heatingExtraVa: 0, coolingExtraVa: 2400);
    expect(n.amps, closeTo(22909.75 / 240, 1e-10));
    expect(n.highestLineAmps, closeTo(38809.75 / 240, 1e-10));
    final design = DwellingDesign2023(
        demandVa: 38809.75,
        options: DwellingDesignOptions(
            dwellingAllowance: true,
            neutralCurrent: n.amps.toString(),
            highestLeg: n.highestLineAmps.toString()));
    expect(design.mainAmps, 175);
    expect(design.hot.size, '1/0 AWG');
    expect(design.neutralWire.size, '3 AWG');
    expect(design.gecCopper.size, '6 AWG');
  });
  test(
      'neutral-connected smaller A/C retains its conservative comparison floor',
      () {
    final n = DwellingNeutral2023(
        loads: const [
          DwellingNeutralLoad(
              key: 'ac', label: 'A/C', va: 1800, use: HvacUse.cooling),
          DwellingNeutralLoad(
              key: 'heat', label: 'Heat', va: 10000, use: HvacUse.heating)
        ],
        connections: const {
          'ac': NeutralConnection.line1,
          'heat': NeutralConnection.lineToLine
        },
        noncoincident: true,
        coolingExtraVa: 450,
        coolingNeutralFloorVa: 450,
        motors: const [
          DwellingNeutralMotor(
              sourceKey: 'ac', va: 1200, volts: 120, use: HvacUse.cooling)
        ]);
    expect(n.amps, 18.75); // (1800 + 450)/120; not component-only 17.5 A
  });
  test('no optional additional over-200 A reduction is silently taken', () {
    final n = DwellingNeutral2023(loads: const [
      DwellingNeutralLoad(
          key: 'general', label: 'General', va: 60000, allowDistributed: true)
    ], connections: const {
      'general': NeutralConnection.distributed
    });
    expect(n.amps, 250);
  });
  test('invalid neutral input and impossible connections fail explicitly', () {
    for (final va in [-1.0, double.nan, double.infinity]) {
      expect(
          () => DwellingNeutral2023(
              loads: [DwellingNeutralLoad(key: 'x', label: 'X', va: va)],
              connections: const {}),
          throwsArgumentError);
    }
    expect(
        () => DwellingNeutral2023(
            loads: const [DwellingNeutralLoad(key: 'x', label: 'X', va: 1200)],
            connections: const {'x': NeutralConnection.distributed}),
        throwsArgumentError);
    expect(
        () => DwellingNeutral2023(loads: const [
              DwellingNeutralLoad(
                  key: 'x', label: 'X', va: 1200, sharedNeutralVa: 2000)
            ], connections: const {}),
        throwsArgumentError);
  });
}

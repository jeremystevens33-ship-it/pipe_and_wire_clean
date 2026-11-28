import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:pipe_and_wire_clean/box_splice_layout.dart';
import 'package:pipe_and_wire_clean/box_connection_workspace.dart';
import 'package:pipe_and_wire_clean/box_connection_plan.dart';
import 'package:pipe_and_wire_clean/box_interior_models.dart';

void main() {
  test('unassigned hots use a neutral tan instead of a phase color', () {
    expect(const BoxInteriorWire(label: '12 AWG', role: 'H').color,
        const Color(0xFFC9B18A));
  });
  test('well separated splices stay at their connected endpoints', () {
    expect(arrangeBoxSplices([80, 220, 380], 500), [80, 220, 380]);
  });
  test(
      'crowded splices spread evenly around their origin and stay inside the box',
      () {
    expect(arrangeBoxSplices([200, 208, 216], 500), [160, 208, 256]);
    final placed = arrangeBoxSplices([0, 1, 2, 499, 500], 500);
    expect(placed.first, greaterThanOrEqualTo(36));
    expect(placed.last, lessThanOrEqualTo(464));
    for (var i = 1; i < placed.length; i++) {
      expect(placed[i] - placed[i - 1], greaterThanOrEqualTo(48));
    }
  });

  testWidgets(
      'circuit assigned last is placed near its top wire ends and save preserves connections',
      (tester) async {
    final plan = BoxConnectionPlan()
      ..circuits = {
        'top1': {1},
        'top2': {1}
      }
      ..splices = [
        {'bottom1', 'bottom2'},
        {'mid1', 'mid2'},
        {'top1', 'top2'}
      ];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: BoxConnectionWorkspace(
                plan: plan,
                deviceCount: 0,
                statusColor: Colors.green,
                onPipeTap: (_) {},
                pipes: [
          for (var p = 1; p <= 2; p++)
            BoxInteriorPipe(id: 'p$p', label: 'Pipe $p', wires: [
              for (final name in ['top', 'mid', 'bottom'])
                BoxInteriorWire(id: '$name$p', role: 'H', label: '12 AWG'),
            ])
        ]))));
    await tester.pumpAndSettle();
    Finder key(String k) => find.byKey(ValueKey(k));
    final top = key('box-junction-top1|top2');
    final bottom = key('box-junction-bottom1|bottom2');
    expect(tester.getCenter(top).dy, lessThan(tester.getCenter(bottom).dy));
    final before = tester.getCenter(top);
    await tester.tap(key('box-wire-end-mid1'));
    await tester.pumpAndSettle();
    await tester.tap(key('box-wire-end-mid2'));
    await tester.pumpAndSettle();
    await tester.tap(key('box-splice'));
    await tester.pumpAndSettle();
    await tester.tap(key('box-wire-zoom-in'));
    await tester.pumpAndSettle();
    await tester.tap(key('box-connections-done'));
    await tester.pumpAndSettle();
    expect(plan.splices.length, 3);
    expect(
        plan.splices,
        containsAll([
          {'bottom1', 'bottom2'},
          {'mid1', 'mid2'},
          {'top1', 'top2'}
        ]));
    expect(plan.circuits, {
      'top1': {1},
      'top2': {1}
    });
    expect(tester.getCenter(top), before);
    expect(tester.getCenter(top).dy, lessThan(tester.getCenter(bottom).dy));
    expect(tester.takeException(), isNull);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_connection_plan.dart';
import 'package:pipe_and_wire_clean/box_connection_workspace.dart';
import 'package:pipe_and_wire_clean/box_interior_models.dart';
import 'package:pipe_and_wire_clean/circuit_phase_colors.dart';

void main() {
  testWidgets(
      'dense fitted endpoints select the visible wire rather than a lower overlapping control',
      (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final plan = BoxConnectionPlan()
      ..system = CircuitColorSystem.highVoltage
      ..circuits = {
        'source': {1}
      }
      ..zoom = (Matrix4.identity()
            ..setEntry(1, 1, .25)
            ..setEntry(1, 3, 50))
          .storage
          .toList();
    // Pipe setup has already entered editing before the first wire is picked.
    plan.workingDraft = BoxConnectionDraft(uses: {}, circuits: {
      'source': {1}
    }, splices: [], system: CircuitColorSystem.highVoltage);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: BoxConnectionWorkspace(
                plan: plan,
                deviceCount: 0,
                statusColor: Colors.green,
                fillAvailableSpace: true,
                onPipeTap: (_) {},
                pipes: [
          BoxInteriorPipe(id: 'p1', label: 'Pipe 1', wires: [
            const BoxInteriorWire(id: 'source', role: 'H', label: '12 AWG'),
            for (var i = 0; i < 11; i++)
              BoxInteriorWire(id: 'extra$i', role: 'H', label: '12 AWG')
          ]),
          BoxInteriorPipe(id: 'p2', label: 'Pipe 2', wires: [
            for (var i = 1; i <= 3; i++)
              BoxInteriorWire(id: 'target$i', role: 'H', label: '12 AWG')
          ])
        ]))));
    await tester.pumpAndSettle();
    Finder key(String value) => find.byKey(ValueKey(value));
    dynamic drawing() =>
        tester.widget<CustomPaint>(key('box-interior-drawing')).painter;
    Future<void> tapVisible(String id) async {
      final dynamic port =
          drawing().ports.firstWhere((dynamic p) => p.end.id == id);
      await tester.tapAt(tester.getTopLeft(key('box-interior-drawing')) +
          (port.tip as Offset));
      await tester.pumpAndSettle();
    }

    final gap = (tester.getCenter(key('box-wire-end-target1')).dy -
            tester.getCenter(key('box-wire-end-target2')).dy)
        .abs();
    expect(gap, lessThan(20)); // All three old 40px tap regions overlap here.
    for (var zoom = 0; zoom < 2; zoom++) {
      for (var i = 1; i <= 3; i++) {
        final positions = {
          for (final dynamic p in drawing().ports) p.end.id: p.tip
        };
        await tapVisible('source');
        await tapVisible('target$i');
        expect(drawing().selected, {'source', 'target$i'});
        expect(drawing().draft.circuits['target$i'], {1});
        for (var other = 1; other <= 3; other++) {
          if (other != i)
            expect(drawing().draft.circuits['target$other'], isNull);
        }
        for (final dynamic p in drawing().ports) {
          expect(
              p.tip, positions[p.end.id]); // Preview must not rearrange rows.
        }
        await tester.tap(key('box-splice'));
        await tester.pumpAndSettle();
        expect(drawing().draft.splices.single, {'source', 'target$i'});
        expect(drawing().draft.circuits['target$i'], {1});
        for (final dynamic p in drawing().ports) {
          expect(p.tip, positions[p.end.id],
              reason:
                  'Splice must not move the chosen endpoint to another row.');
        }
        await tester.tap(key('box-undo'));
        await tester.pumpAndSettle();
        final rect = tester.getRect(key('box-fixed-frame'));
        await tester.tapAt(Offset(rect.center.dx, rect.bottom - 70));
        await tester.pumpAndSettle();
      }
      await tester.tap(key('box-wire-zoom-in'));
      await tester.pumpAndSettle();
    }
    expect(plan.splices, isEmpty);
    expect(tester.takeException(), isNull);
  });
}

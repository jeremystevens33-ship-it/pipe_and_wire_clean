import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_connection_workspace.dart';
import 'package:pipe_and_wire_clean/box_connection_plan.dart';
import 'package:pipe_and_wire_clean/box_interior_models.dart';
import 'package:pipe_and_wire_clean/box_conductor_uses.dart';
import 'package:pipe_and_wire_clean/circuit_phase_colors.dart';

void main() {
  testWidgets('empty conduits remain visible and tappable before adding wires',
      (tester) async {
    String? reviewed;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: BoxConnectionWorkspace(
                pipes: const [
          BoxInteriorPipe(id: 'one', label: 'Pipe 1', wires: []),
          BoxInteriorPipe(id: 'two', label: 'Pipe 2', wires: [])
        ],
                deviceCount: 0,
                statusColor: Colors.green,
                onPipeTap: (pipe) => reviewed = pipe.id))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('box-view-pipe-two')));
    await tester.pumpAndSettle();
    expect(find.text('Pipe 2 · setup'), findsOneWidget);
    expect(reviewed, isNull); // Tapping the pipe opens setup, not inventory details.
    expect(tester.takeException(), isNull);
  });
  test('circuit presets use the Reference Hub phase pairs and repeat', () {
    for (final number in [1, 2, 7, 8, 37, 38]) {
      expect(circuitPhaseColor(CircuitColorSystem.lowVoltage, number),
          Colors.black);
      expect(circuitPhaseColor(CircuitColorSystem.highVoltage, number),
          const Color(0xFF795548));
    }
    expect(circuitPhaseColor(CircuitColorSystem.lowVoltage, 4), Colors.red);
    expect(circuitPhaseColor(CircuitColorSystem.highVoltage, 4), Colors.orange);
    expect(circuitPhaseColor(CircuitColorSystem.lowVoltage, 42), Colors.blue);
    expect(
        circuitPhaseColor(CircuitColorSystem.highVoltage, 42), Colors.yellow);
  });

  test(
      'draft snapshots preserve shared assignments and do not mutate their original',
      () {
    final original = BoxConnectionDraft(uses: {
      'a': const BoxConductorChoice(BoxConductorUse.pullThrough, 'b'),
      'b': const BoxConductorChoice(BoxConductorUse.pullThrough, 'a')
    }, circuits: {
      'a': {1, 3}
    }, splices: [
      {'c', 'd', 'e'}
    ], system: CircuitColorSystem.lowVoltage);
    final changed = original.copy()..disconnect({'a', 'c'});
    changed.circuits['a']!.add(5);
    expect(original.uses['a']!.partnerId, 'b');
    expect(original.circuits['a'], {1, 3});
    expect(original.splices.single, {'c', 'd', 'e'});
    expect(changed.uses['b']!.partnerId, isNull);
    expect(changed.splices.single, {'d', 'e'});
  });

  testWidgets(
      'assign circuit, select circuit, splice, undo, cancel and pull-through retain distinct counts',
      (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final plan = BoxConnectionPlan();
    final preview = GlobalKey();
    BoxConnectionDraft? saved;
    final pipes = [
      for (var p = 1; p <= 2; p++)
        BoxInteriorPipe(id: 'p$p', label: 'Pipe $p', wires: [
          // Deliberately different inventory order: layout must still sort by role.
          if (p == 2)
            BoxInteriorWire(
                id: 'n$p', role: 'N', label: '12 AWG', matchKey: '12N'),
          BoxInteriorWire(
              id: 'h$p', role: 'H', label: '12 AWG', matchKey: '12H'),
          if (p == 1)
            BoxInteriorWire(
                id: 'n$p', role: 'N', label: '12 AWG', matchKey: '12N'),
        ])
    ];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: RepaintBoundary(
                    key: preview,
                    child: BoxConnectionWorkspace(
                        pipes: pipes,
                        deviceCount: 0,
                        statusColor: Colors.green,
                        plan: plan,
                        onSaved: (draft) => saved = draft,
                        onPipeTap: (_) {}))))));
    await tester.pumpAndSettle();
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> selectAll() async {
      for (final id in ['h1', 'n1', 'h2', 'n2']) {
        await tap(find.byKey(ValueKey('box-wire-end-$id')));
      }
    }

    Future<void> capture(String name) async {
      final render =
          preview.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await render.toImage(pixelRatio: 1.5);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('.dart_tool/$name.png')
            .writeAsBytes(data!.buffer.asUint8List());
        image.dispose();
      });
    }

    await tap(find.byKey(const ValueKey('box-circuit-system')));
    expect(find.text('277/480V'), findsOneWidget);
    expect(
        tester.getCenter(find.byKey(const ValueKey('box-wire-end-h2'))).dy,
        lessThan(tester
            .getCenter(find.byKey(const ValueKey('box-wire-end-n2')))
            .dy));
    await selectAll();
    await tap(find.byKey(const ValueKey('box-splice')));
    expect(find.text('Assign circuits first, or select just one wire role.'),
        findsOneWidget);
    expect(saved, isNull);

    await tap(find.byKey(const ValueKey('box-more-actions')));
    await tap(find.text('Assign circuit'));
    await tap(find.byKey(const ValueKey('box-circuit-number')));
    await tap(find.text('Circuit 3 · Phase B').last);
    await tap(find.byKey(const ValueKey('box-circuit-assign-save')));
    expect(plan.circuits, isEmpty); // Draft only until Done.
    await selectAll();
    await tap(find.byKey(const ValueKey('box-splice')));
    await tap(find.byKey(const ValueKey('box-connections-done')));
    expect(plan.splices.length, 2); // H and N remain separate groups.
    await capture('box_splice_grid_preview');
    expect(plan.system, CircuitColorSystem.highVoltage);
    expect(
        plan.circuits.values
            .every((circuits) => circuits.length == 1 && circuits.contains(3)),
        isTrue);
    expect(
        saved!.uses.values
            .every((use) => use.use == BoxConductorUse.spliceOrTermination),
        isTrue);

    await selectAll();
    await tap(find.byKey(const ValueKey('box-more-actions')));
    await tap(find.text('Pass through').last);
    await tap(find.byKey(const ValueKey('box-connect-through')));
    await tap(find.byKey(const ValueKey('box-undo')));
    await tap(find.byKey(const ValueKey('box-connections-done')));
    expect(plan.splices.length, 2);
    expect(saved!.uses.values.every((use) => use.partnerId == null), isTrue);

    await selectAll();
    await tap(find.byKey(const ValueKey('box-more-actions')));
    await tap(find.text('Pass through').last);
    await tap(find.byKey(const ValueKey('box-connect-through')));
    await tap(find.byKey(const ValueKey('box-undo')));
    await tap(find.byKey(const ValueKey('box-connections-done')));
    expect(plan.splices.length, 2);
    expect(saved!.uses.values.every((use) => use.partnerId == null), isTrue);

    await selectAll();
    await tap(find.byKey(const ValueKey('box-more-actions')));
    await tap(find.text('Pass through').last);
    await tap(find.byKey(const ValueKey('box-connect-through')));
    await tap(find.byKey(const ValueKey('box-connections-done')));
    expect(plan.splices, isEmpty);
    expect(saved!.uses['h1']!.partnerId, 'h2');
    expect(saved!.uses['n1']!.partnerId, 'n2');
    await capture('box_through_grid_preview');
    expect(
        boxConductorVolume([
          for (final entry in saved!.uses.entries)
            BoxConductorEntry(
                id: entry.key,
                pipeId: entry.key.endsWith('1') ? 'p1' : 'p2',
                label: entry.key,
                matchKey: entry.key.startsWith('h') ? '12H' : '12N',
                volume: 2.25,
                use: entry.value.use,
                partnerId: entry.value.partnerId)
        ]),
        4.5);
    Offset end(String id) => tester.getCenter(find.byKey(ValueKey('box-wire-end-$id')));
    final before = (end('h1').dy - end('n1').dy).abs();
    final x = end('h1').dx;
    await tap(find.byKey(const ValueKey('box-wire-zoom-in')));
    expect((end('h1').dy - end('n1').dy).abs(), greaterThan(before));
    expect(end('h1').dx, closeTo(x, .01));
    expect(tester.takeException(), isNull);
  });
}

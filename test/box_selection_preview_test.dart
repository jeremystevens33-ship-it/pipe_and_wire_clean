import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_connection_plan.dart';
import 'package:pipe_and_wire_clean/box_connection_workspace.dart';
import 'package:pipe_and_wire_clean/box_interior_models.dart';
import 'package:pipe_and_wire_clean/circuit_phase_colors.dart';

void main() {
  for (final staleAssignment in [false, true]) {
    testWidgets(
        'abandoned circuit preview restores original labels; stale assignment=$staleAssignment',
        (tester) async {
      tester.view.physicalSize = const Size(432, 960);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final plan = BoxConnectionPlan()
        ..system = CircuitColorSystem.highVoltage
        ..byColor = false
        ..circuits = {
          'brown': {1},
          'orange': {3},
          if (staleAssignment) 'target': {1}
        }
        ..panels = {
          'brown': 'LP-1',
          'orange': 'LP-1',
          if (staleAssignment) 'target': 'LP-1'
        };
      final controller = BoxWorkspaceController();
      addTearDown(controller.guidance.dispose);
      Widget screen() => MaterialApp(
              home: Scaffold(
                  body: BoxConnectionWorkspace(
                      plan: plan,
                      controller: controller,
                      fillAvailableSpace: true,
                      deviceCount: 0,
                      statusColor: Colors.green,
                      onPipeTap: (_) {},
                      pipes: const [
                BoxInteriorPipe(id: 'p1', label: 'Pipe 1', wires: [
                  BoxInteriorWire(id: 'brown', role: 'H', label: '12 AWG'),
                  BoxInteriorWire(id: 'orange', role: 'H', label: '12 AWG')
                ]),
                BoxInteriorPipe(id: 'p2', label: 'Pipe 2', wires: [
                  BoxInteriorWire(id: 'target', role: 'H', label: '12 AWG')
                ])
              ])));
      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();
      Finder key(String value) => find.byKey(ValueKey(value));
      dynamic drawing() =>
          tester.widget<CustomPaint>(key('box-interior-drawing')).painter;
      Future<void> tap(String value) async {
        await tester.tap(key(value));
        await tester.pumpAndSettle();
      }

      Future<void> blank() async {
        final frame = tester.getRect(key('box-fixed-frame'));
        await tester.tapAt(Offset(frame.center.dx, frame.bottom - 90));
        await tester.pumpAndSettle();
      }

      await tap('box-wire-end-brown');
      await tap('box-wire-end-target');
      expect(drawing().draft.circuits['target'], {1});
      expect(plan.workingDraft!.circuits['target'],
          staleAssignment ? {1} : isNull);
      await blank();
      expect(
          drawing().draft.circuits['target'], staleAssignment ? {1} : isNull);
      await tap('box-wire-end-orange');
      await tap('box-wire-end-target');
      expect(drawing().draft.circuits['target'], {3});
      expect(plan.workingDraft!.circuits['target'],
          staleAssignment ? {1} : isNull);
      // Deselecting the source also cancels its temporary color on the target.
      await tap('box-wire-end-orange');
      expect(
          drawing().draft.circuits['target'], staleAssignment ? {1} : isNull);
      await blank();
      await tap('box-wire-end-orange');
      await tap('box-wire-end-target');
      await tap('box-splice');
      expect(plan.workingDraft!.splices.single, {'orange', 'target'});
      expect(plan.workingDraft!.circuits['target'], {3});
      await tap('box-undo');
      expect(plan.workingDraft!.splices, isEmpty);
      expect(plan.workingDraft!.circuits['target'],
          staleAssignment ? {1} : isNull);
      await tap('box-redo');
      await tap('box-connections-done');
      expect(plan.splices.single, {'orange', 'target'});
      expect(plan.circuits['target'], {3});
      expect(plan.circuits['brown'], {1});
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'Done and leaving the screen never save unconfirmed assignment preview',
      (tester) async {
    final plan = BoxConnectionPlan()
      ..circuits = {
        'source': {3}
      };
    final controller = BoxWorkspaceController();
    addTearDown(controller.guidance.dispose);
    Widget screen() => MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(
                    child: BoxConnectionWorkspace(
                        plan: plan,
                        controller: controller,
                        deviceCount: 0,
                        statusColor: Colors.green,
                        onPipeTap: (_) {},
                        pipes: const [
              BoxInteriorPipe(id: 'p1', label: 'Pipe 1', wires: [
                BoxInteriorWire(id: 'source', role: 'H', label: '12 AWG')
              ]),
              BoxInteriorPipe(id: 'p2', label: 'Pipe 2', wires: [
                BoxInteriorWire(id: 'target', role: 'H', label: '12 AWG')
              ])
            ]))));
    Future<void> select() async {
      for (final id in ['target', 'source']) {
        await tester.tap(find.byKey(ValueKey('box-wire-end-$id')));
        await tester.pumpAndSettle();
      }
    }

    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    await select();
    controller.finish!();
    await tester.pumpAndSettle();
    expect(plan.circuits, {
      'source': {3}
    });
    expect(plan.splices, isEmpty);
    await select();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(plan.workingDraft!.circuits, {
      'source': {3}
    });
    expect(plan.selectedEnds, isEmpty);
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    final dynamic painter = tester
        .widget<CustomPaint>(find.byKey(const ValueKey('box-interior-drawing')))
        .painter;
    expect(painter.draft.circuits['target'], isNull);
    expect(tester.takeException(), isNull);
  });
}

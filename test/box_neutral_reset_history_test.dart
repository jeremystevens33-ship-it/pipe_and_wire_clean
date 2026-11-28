import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_connection_plan.dart';
import 'package:pipe_and_wire_clean/box_connection_workspace.dart';
import 'package:pipe_and_wire_clean/box_device.dart';
import 'package:pipe_and_wire_clean/box_interior_models.dart';

void main() {
  testWidgets(
      'shared neutrals splice, retain device branch, undo redo and reset through a rebound controller',
      (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final plan = BoxConnectionPlan()
      ..circuits = {
        'n1': {1, 3, 5},
        'n2': {1}
      }
      ..panels = {'n1': 'LP-1', 'n2': 'lp-1'}
      ..deviceKinds = {0: BoxDeviceKind.light}
      ..deviceLinks = [
        const BoxDeviceLink(0, 'n1'),
        const BoxDeviceLink(0, 'h1')
      ];
    final first = BoxWorkspaceController(), second = BoxWorkspaceController();
    addTearDown(first.guidance.dispose);
    addTearDown(second.guidance.dispose);
    var controller = first;
    late StateSetter rebuild;
    Widget screen() => MaterialApp(
            home: Scaffold(body: StatefulBuilder(builder: (context, update) {
          rebuild = update;
          return BoxConnectionWorkspace(
              plan: plan,
              controller: controller,
              deviceCount: 1,
              statusColor: Colors.green,
              fillAvailableSpace: true,
              onPipeTap: (_) {},
              pipes: const [
                BoxInteriorPipe(id: 'p1', label: 'Pipe 1', wires: [
                  BoxInteriorWire(id: 'h1', role: 'H', label: '12 AWG'),
                  BoxInteriorWire(id: 'n1', role: 'N', label: '12 AWG')
                ]),
                BoxInteriorPipe(id: 'p2', label: 'Pipe 2', wires: [
                  BoxInteriorWire(id: 'n2', role: 'N', label: '12 AWG')
                ])
              ]);
        })));
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    Finder key(String value) => find.byKey(ValueKey(value));
    Future<void> tap(String value) async {
      await tester.tap(key(value));
      await tester.pumpAndSettle();
    }

    await tap('box-wire-end-n1');
    await tap('box-wire-end-n2');
    await tap('box-splice');
    expect(plan.workingDraft!.splices.single, {'n1', 'n2'});
    expect(plan.workingDraft!.circuits['n2'], {1, 3, 5});
    expect(plan.workingDraft!.deviceLinks.first.pigtail, isTrue);
    final frame = tester.getRect(key('box-fixed-frame'));
    expect(frame.contains(tester.getCenter(key('box-undo'))), isTrue);
    expect(tester.getCenter(key('box-undo')).dx, greaterThan(frame.center.dx));
    await tap('box-undo');
    expect(plan.workingDraft!.splices, isEmpty);
    expect(plan.workingDraft!.deviceLinks.first.pigtail, isFalse);
    await tap('box-redo');
    expect(plan.workingDraft!.splices.single, {'n1', 'n2'});
    await tap('box-connections-done');
    expect(plan.splices.single, {'n1', 'n2'});
    await tap('box-undo');
    expect(plan.workingDraft!.splices, isEmpty);
    await tap('box-redo');
    await tap('box-connections-done');
    expect(plan.splices.single, {'n1', 'n2'});
    final dynamic painter =
        tester.widget<CustomPaint>(key('box-interior-drawing')).painter;
    final size = tester.getSize(key('box-interior-drawing'));
    final rect = boxDevicePositions(1, size).single.rect;
    // Even the light symbol uses role-based side terminals, never top entry.
    expect(painter.wireAt(Offset(rect.left - 5, rect.top + 37)), 'n1');
    expect(painter.wireAt(Offset(rect.right + 5, rect.top + 37)), 'h1');
    rebuild(() => controller = second);
    await tester.pumpAndSettle();
    expect(second.reset, isNotNull);
    second.reset!();
    await tester.pumpAndSettle();
    expect(plan.splices, isEmpty);
    expect(plan.circuits, isEmpty);
    expect(plan.panels, isEmpty);
    expect(plan.deviceLinks, isEmpty);
    expect(key('box-junction-n1|n2'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(plan.splices, isEmpty);
    expect(plan.workingDraft, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('neutrals from different named panels give an explicit message',
      (tester) async {
    final plan = BoxConnectionPlan()
      ..circuits = {
        'n1': {1},
        'n2': {1, 3, 5}
      }
      ..panels = {'n1': 'LP-1', 'n2': 'LP-2'};
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: BoxConnectionWorkspace(
                    plan: plan,
                    deviceCount: 0,
                    statusColor: Colors.green,
                    onPipeTap: (_) {},
                    pipes: [
          for (var p = 1; p <= 2; p++)
            BoxInteriorPipe(
                id: 'p$p',
                label: 'Pipe $p',
                wires: [BoxInteriorWire(id: 'n$p', role: 'N', label: '12 AWG')])
        ])))));
    await tester.pumpAndSettle();
    for (final id in ['n1', 'n2']) {
      await tester.tap(find.byKey(ValueKey('box-wire-end-$id')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const ValueKey('box-splice')));
    await tester.pumpAndSettle();
    expect(find.textContaining('different panel names'), findsOneWidget);
    expect(plan.workingDraft?.splices ?? [], isEmpty);
    expect(tester.takeException(), isNull);
  });
}

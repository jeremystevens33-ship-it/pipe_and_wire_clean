import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_connection_plan.dart';
import 'package:pipe_and_wire_clean/box_connection_workspace.dart';
import 'package:pipe_and_wire_clean/box_conductor_uses.dart';
import 'package:pipe_and_wire_clean/box_device.dart';
import 'package:pipe_and_wire_clean/box_interior_models.dart';
import 'package:pipe_and_wire_clean/box_pipe_setup_dialog.dart';
import 'package:pipe_and_wire_clean/circuit_phase_colors.dart';

void main() {
  testWidgets(
      'pipe setup relabels an existing splice and preserves device pigtail',
      (tester) async {
    final original = BoxConnectionDraft(uses: {
      for (final id in ['h1', 'h2'])
        id: const BoxConductorChoice(BoxConductorUse.spliceOrTermination, null)
    }, circuits: {}, splices: [
      {'h1', 'h2'}
    ], deviceLinks: [
      const BoxDeviceLink(0, 'h1', pigtail: true)
    ], system: CircuitColorSystem.lowVoltage);
    BoxConnectionDraft? saved;
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () async {
                      final result = await showBoxPipeSetup(
                          context,
                          'Pipe 1',
                          [(id: 'h1', code: 'P1-H1', role: 'H')],
                          original,
                          false);
                      saved = result?.$1;
                    },
                    child: const Text('Setup'))))));
    await tester.tap(find.text('Setup'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('box-pipe-circuit-h1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Circuit 7').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('box-pipe-setup-save')));
    await tester.pumpAndSettle();
    expect(saved!.splices.single, {'h1', 'h2'});
    expect(saved!.circuits, {
      'h1': {7},
      'h2': {7}
    });
    expect(saved!.deviceLinks.single.pigtail, isTrue);
    expect(original.circuits, isEmpty);
  });

  test('metadata propagation preserves an unbroken pass-through pair', () {
    final draft = BoxConnectionDraft(uses: {
      'a': const BoxConductorChoice(BoxConductorUse.pullThrough, 'b'),
      'b': const BoxConductorChoice(BoxConductorUse.pullThrough, 'a')
    }, circuits: {
      'a': {9}
    }, panels: {
      'a': 'LP-2'
    }, splices: [], system: CircuitColorSystem.lowVoltage);
    draft.propagateMetadata({'a'});
    expect(draft.circuits['b'], {9});
    expect(draft.panels['b'], 'LP-2');
    expect(draft.uses['a']!.partnerId, 'b');
    expect(draft.uses['b']!.use, BoxConductorUse.pullThrough);
  });

  testWidgets(
      'direct device connection stays at its endpoint and neutral detail explains its branch',
      (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final plan = BoxConnectionPlan()
      ..deviceKinds = {0: BoxDeviceKind.receptacle}
      ..deviceLinks = [
        const BoxDeviceLink(0, 'h7'),
        const BoxDeviceLink(0, 'n1', pigtail: true)
      ]
      ..splices = [
        {'h9', 'out9'},
        {'n1', 'n3'}
      ]
      ..circuits = {
        'h7': {7},
        'h9': {9},
        'out9': {9},
        'n1': {7, 9, 11},
        'n3': {7, 9, 11}
      };
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: BoxConnectionWorkspace(
                plan: plan,
                deviceCount: 1,
                statusColor: Colors.green,
                onPipeTap: (_) {},
                pipes: const [
          BoxInteriorPipe(id: 'p1', label: 'Pipe 1', wires: [
            BoxInteriorWire(id: 'h7', role: 'H', label: '12 AWG'),
            BoxInteriorWire(id: 'h9', role: 'H', label: '12 AWG'),
            BoxInteriorWire(id: 'n1', role: 'N', label: '12 AWG')
          ]),
          BoxInteriorPipe(id: 'p3', label: 'Pipe 3', wires: [
            BoxInteriorWire(id: 'out9', role: 'H', label: '12 AWG'),
            BoxInteriorWire(id: 'n3', role: 'N', label: '12 AWG')
          ])
        ]))));
    await tester.pumpAndSettle();
    Finder key(String value) => find.byKey(ValueKey(value));
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    expect(key('box-junction-h7'), findsNothing);
    expect(key('box-wire-end-h7'), findsOneWidget);
    expect(key('box-device-0'), findsOneWidget);
    expect(key('box-junction-h9|out9'), findsOneWidget);
    await tap(key('box-wire-end-h9'));
    await tap(key('box-more-actions'));
    await tap(find.text('Assign circuit'));
    tester
        .widget<DropdownButton<int>>(key('box-circuit-number'))
        .onChanged!(11);
    await tester.pumpAndSettle();
    await tap(key('box-circuit-assign-save'));
    await tap(key('box-connections-done'));
    expect(plan.splices, [
      {'h9', 'out9'},
      {'n1', 'n3'}
    ]);
    expect(plan.circuits['out9'], {11});
    expect(plan.deviceLinks.length, 2);
    await tap(key('box-junction-n1|n3'));
    expect(find.textContaining('Shared neutral for circuits 7 / 9 / 11'),
        findsOneWidget);
    expect(find.text('Pigtail from this splice → D1 · Receptacle'),
        findsOneWidget);
    expect(find.textContaining('continues onward'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

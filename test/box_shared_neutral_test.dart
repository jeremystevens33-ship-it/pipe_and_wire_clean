import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_neutral_circuit_dialog.dart';
import 'package:pipe_and_wire_clean/box_connection_workspace.dart';
import 'package:pipe_and_wire_clean/box_connection_plan.dart';
import 'package:pipe_and_wire_clean/box_conductor_uses.dart';
import 'package:pipe_and_wire_clean/box_interior_models.dart';

void main() {
  testWidgets(
      'neutral picker selects 1/3/5 together, restores them, cancels and clears',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var circuits = <int>{1};
    await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!),
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () async {
                      final result = await showBoxNeutralCircuits(context,
                          circuits: circuits, panel: 'LP-1');
                      if (result != null) circuits = result.$1;
                    },
                    child: const Text('Assign neutral'))))));
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Finder key(String k) => find.byKey(ValueKey(k));
    await tap(find.text('Assign neutral'));
    await tap(key('box-neutral-circuit-3'));
    await tap(key('box-neutral-circuit-5'));
    expect(find.text('Shared with: 1 / 3 / 5'), findsOneWidget);
    expect(circuits, {1}); // Draft until Assign.
    await tap(key('box-neutral-circuits-assign'));
    expect(circuits, {1, 3, 5});
    await tap(find.text('Assign neutral'));
    for (final n in [1, 3, 5]) {
      expect(tester.widget<FilterChip>(key('box-neutral-circuit-$n')).selected,
          isTrue);
    }
    await tap(key('box-neutral-circuit-3'));
    expect(find.text('Shared with: 1 / 5'), findsOneWidget);
    await tap(find.text('Cancel'));
    expect(circuits, {1, 3, 5});
    await tap(find.text('Assign neutral'));
    await tap(key('box-neutral-circuits-clear'));
    await tap(key('box-neutral-circuits-assign'));
    expect(circuits, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'shared neutral splice saves the full set and panel without changing hot labels or fill',
      (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final plan = BoxConnectionPlan()
      ..circuits = {
        'n1': {1},
        'n2': {1},
        'h1': {7}
      }
      ..splices = [
        {'n1', 'n2'}
      ];
    BoxConnectionDraft? saved;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: BoxConnectionWorkspace(
                plan: plan,
                onSaved: (d) => saved = d,
                onPipeTap: (_) {},
                deviceCount: 0,
                statusColor: Colors.green,
                pipes: [
          for (var p = 1; p <= 2; p++)
            BoxInteriorPipe(id: 'p$p', label: 'Pipe $p', wires: [
              BoxInteriorWire(id: 'h$p', label: '12 AWG', role: 'H'),
              BoxInteriorWire(id: 'n$p', label: '12 AWG', role: 'N'),
            ])
        ]))));
    await tester.pumpAndSettle();
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Finder key(String k) => find.byKey(ValueKey(k));
    await tap(key('box-junction-n1|n2'));
    await tap(find.text('Circuit / panel'));
    expect(find.text('Neutral circuits'), findsOneWidget);
    tester.widget<TextFormField>(find.byType(TextFormField)).controller!.text =
        'LP-1';
    await tester.pump();
    await tap(key('box-neutral-circuit-3'));
    await tap(key('box-neutral-circuit-5'));
    await tap(key('box-neutral-circuits-assign'));
    expect(plan.circuits['n1'], {1});
    await tap(key('box-connections-done'));
    expect(plan.circuits['n1'], {1, 3, 5});
    expect(plan.circuits['n2'], {1, 3, 5});
    expect(plan.circuits['h1'], {7});
    expect(plan.circuits['h2'], isNull);
    expect(plan.panels['n1'], 'LP-1');
    expect(plan.panels['n2'], 'LP-1');
    expect(plan.splices.single, {'n1', 'n2'});
    expect(
        boxConductorVolume([
          for (final entry in saved!.uses.entries)
            BoxConductorEntry(
                id: entry.key,
                pipeId: entry.key.endsWith('1') ? 'p1' : 'p2',
                label: entry.key,
                matchKey: entry.key.startsWith('n') ? '12N' : '12H',
                volume: 2.25,
                use: entry.value.use,
                partnerId: entry.value.partnerId)
        ]),
        9);
    final dynamic drawing =
        tester.widget<CustomPaint>(key('box-interior-drawing')).painter;
    expect(
        (drawing.junctions as List)
            .firstWhere((dynamic n) => n.id == 'n1|n2')
            .label,
        '1/3/5');
    await tap(key('box-junction-n1|n2'));
    expect(find.textContaining('Circuits 1 / 3 / 5'), findsNWidgets(2));
    await tap(find.text('Circuit / panel'));
    for (final n in [1, 3, 5]) {
      expect(tester.widget<FilterChip>(key('box-neutral-circuit-$n')).selected,
          isTrue);
    }
    await tap(key('box-neutral-circuit-3'));
    await tap(find.text('Cancel'));
    expect(plan.circuits['n1'], {1, 3, 5});
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'assigning one end of a continuous neutral preserves the pass-through and labels both ends',
      (tester) async {
    final plan = BoxConnectionPlan();
    BoxConnectionDraft? saved;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: BoxConnectionWorkspace(
                plan: plan,
                onSaved: (d) => saved = d,
                onPipeTap: (_) {},
                deviceCount: 0,
                statusColor: Colors.green,
                pipes: [
          for (var p = 1; p <= 2; p++)
            BoxInteriorPipe(id: 'p$p', label: 'Pipe $p', wires: [
              BoxInteriorWire(
                  id: 'n$p',
                  label: '12 AWG',
                  role: 'N',
                  matchKey: '12N',
                  use: BoxConductorUse.pullThrough,
                  partnerId: 'n${3 - p}'),
            ])
        ]))));
    await tester.pumpAndSettle();
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Finder key(String k) => find.byKey(ValueKey(k));
    await tap(key('box-wire-end-n1'));
    await tap(key('box-more-actions'));
    await tap(find.text('Assign circuit'));
    for (final n in [1, 3, 5]) {
      await tap(key('box-neutral-circuit-$n'));
    }
    await tap(key('box-neutral-circuits-assign'));
    await tap(key('box-connections-done'));
    expect(plan.circuits, {
      'n1': {1, 3, 5},
      'n2': {1, 3, 5}
    });
    expect(saved!.uses['n1']!.partnerId, 'n2');
    expect(saved!.uses['n2']!.partnerId, 'n1');
    expect(
        saved!.uses.values.every((u) => u.use == BoxConductorUse.pullThrough),
        isTrue);
    expect(
        boxConductorVolume([
          for (final e in saved!.uses.entries)
            BoxConductorEntry(
                id: e.key,
                pipeId: e.key == 'n1' ? 'p1' : 'p2',
                label: e.key,
                matchKey: '12N',
                volume: 2.25,
                use: e.value.use,
                partnerId: e.value.partnerId)
        ]),
        2.25);
    expect(tester.takeException(), isNull);
  });
}

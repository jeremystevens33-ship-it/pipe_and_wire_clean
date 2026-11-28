import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_connection_plan.dart';
import 'package:pipe_and_wire_clean/box_connection_workspace.dart';
import 'package:pipe_and_wire_clean/box_conductor_uses.dart';
import 'package:pipe_and_wire_clean/box_interior_models.dart';

void main() {
  testWidgets(
      'tap drawn wire reviews its splice or continuous pass-through without editing',
      (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final plan = BoxConnectionPlan()
      ..splices = [
        {'h1', 'h2'}
      ];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: BoxConnectionWorkspace(
                plan: plan,
                deviceCount: 0,
                statusColor: Colors.green,
                fillAvailableSpace: true,
                onPipeTap: (_) {},
                pipes: [
          for (var p = 1; p <= 2; p++)
            BoxInteriorPipe(id: 'p$p', label: 'Pipe $p', wires: [
              BoxInteriorWire(id: 'h$p', role: 'H', label: '12 AWG'),
              BoxInteriorWire(
                  id: 'n$p',
                  role: 'N',
                  label: '12 AWG',
                  matchKey: '12N',
                  use: BoxConductorUse.pullThrough,
                  partnerId: 'n${3 - p}')
            ])
        ]))));
    await tester.pumpAndSettle();
    Finder key(String value) => find.byKey(ValueKey(value));
    Future<void> review(String id) async {
      final dynamic painter =
          tester.widget<CustomPaint>(key('box-interior-drawing')).painter;
      final dynamic port =
          painter.ports.firstWhere((dynamic p) => p.end.id == id);
      final point = Offset.lerp(port.from as Offset, port.tip as Offset, .4)!;
      await tester
          .tapAt(tester.getTopLeft(key('box-interior-drawing')) + point);
      await tester.pumpAndSettle();
    }

    await review('h1');
    expect(find.textContaining('spliced together here'), findsOneWidget);
    expect(find.textContaining('P1-H1'), findsOneWidget);
    expect(find.textContaining('P2-H1'), findsOneWidget);
    expect(plan.workingDraft, isNull);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await review('n1');
    expect(find.textContaining('One unbroken wire passes between these pipes'),
        findsOneWidget);
    expect(find.text('P1-N1 · No circuit assigned'), findsOneWidget);
    expect(find.textContaining('P2-N1'), findsOneWidget);
    expect(plan.splices.single, {'h1', 'h2'});
    expect(plan.workingDraft, isNull);
    expect(tester.takeException(), isNull);
  });
}

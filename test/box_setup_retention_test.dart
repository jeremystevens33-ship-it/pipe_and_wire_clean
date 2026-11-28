import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_connection_workspace.dart';
import 'package:pipe_and_wire_clean/box_connection_plan.dart';
import 'package:pipe_and_wire_clean/box_interior_models.dart';
import 'package:pipe_and_wire_clean/keypad_6.dart' show AlphaInputKeypad;

void main() {
  testWidgets(
      'app keypad and setup draft survive Back, leaving the screen and reopening',
      (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final plan = BoxConnectionPlan();
    Widget screen() => MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
            body: SingleChildScrollView(
                child: BoxConnectionWorkspace(
                    plan: plan,
                    pipes: const [
                      BoxInteriorPipe(id: 'p', label: 'Pipe 1', wires: [
                        BoxInteriorWire(id: 'h', label: '12 AWG', role: 'H'),
                        BoxInteriorWire(id: 'n', label: '12 AWG', role: 'N'),
                      ])
                    ],
                    deviceCount: 0,
                    statusColor: Colors.green,
                    onPipeTap: (_) {}))));
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    Finder key(String id) => find.byKey(ValueKey(id));
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    await tap(key('box-setup-method'));
    await tap(find.text('By circuit').last);
    await tap(key('box-view-pipe-p'));
    await tap(key('box-pipe-circuit-h'));
    await tap(find.text('Circuit 3').last);
    await tap(key('box-pipe-neutral-h'));
    await tap(find.text('P1-N1').last);
    expect(tester.widget<TextField>(find.byType(TextField)).keyboardType,
        TextInputType.none);
    await tap(find.byType(TextFormField));
    await tap(find.text('P').last);
    await tap(find.text('L').last);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'PL');
    tester.widget<AlphaInputKeypad>(find.byType(AlphaInputKeypad)).onTap('✔');
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle(); // No Apply.
    expect(key('box-connections-done'), findsOneWidget);
    expect(plan.circuits,
        isEmpty); // Working draft remains distinct from saved connections.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(key('box-connections-done'), findsOneWidget);
    await tap(key('box-flow-back'));
    await tap(key('box-setup-open'));
    expect(
        tester.widget<DropdownButton<int>>(key('box-pipe-circuit-h')).value, 3);
    expect(
        tester.widget<DropdownButton<String>>(key('box-pipe-neutral-h')).value,
        'n');
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'PL');
    // An explicit Cancel discards only the new change, retaining the previous draft.
    await tap(key('box-pipe-circuit-h'));
    await tap(find.text('Circuit 5').last);
    await tap(find.text('Cancel').last);
    await tap(key('box-wire-end-h'));
    await tap(key('box-connections-done'));
    expect(plan.circuits['h'], {3});
    expect(plan.circuits['n'], {3});
    expect(plan.panels['h'], 'PL');
    expect(tester.takeException(), isNull);
  });
}

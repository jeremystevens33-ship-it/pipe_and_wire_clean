import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_app_dialog.dart';
import 'package:pipe_and_wire_clean/box_panel_name_field.dart';
import 'package:pipe_and_wire_clean/box_pipe_setup_dialog.dart';
import 'package:pipe_and_wire_clean/box_connection_plan.dart';
import 'package:pipe_and_wire_clean/circuit_phase_colors.dart';
import 'package:pipe_and_wire_clean/keypad_6.dart' show AlphaInputKeypad;

void main() {
  testWidgets(
      'panel label remains visible when opening keypad inside a populated pipe setup',
      (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () => showBoxPipeSetup(
                        context,
                        'Pipe 1',
                        [
                          for (var i = 0; i < 6; i++)
                            (id: 'h$i', code: 'P1-H${i + 1}', role: 'H')
                        ],
                        BoxConnectionDraft(
                            uses: {},
                            circuits: {},
                            splices: [],
                            system: CircuitColorSystem.highVoltage),
                        true),
                    child: const Text('Setup'))))));
    await tester.tap(find.text('Setup'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextFormField));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(AlphaInputKeypad)).width,
        greaterThanOrEqualTo(400));
    final label = find.byKey(const ValueKey('box-panel-label'));
    final scroll = find
        .ancestor(of: label, matching: find.byType(SingleChildScrollView))
        .first;
    expect(tester.getRect(scroll).contains(tester.getTopLeft(label)), isTrue);
    expect(
        tester.getRect(scroll).contains(tester.getBottomRight(label)), isTrue);
    expect(tester.getCenter(find.text('-')).dy,
        tester.getCenter(find.text('M')).dy);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'simple panel keypad fits a small phone and accepts a quick panel name',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var name = '';
    await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.3)),
            child: child!),
        home: Scaffold(
            body: BoxAppDialog(
                title: const Text('Panel'),
                scrollable: true,
                content: BoxPanelNameField(
                    initialValue: '', onChanged: (v) => name = v)))));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextFormField));
    await tester.pumpAndSettle();
    expect(find.byType(AlphaInputKeypad), findsOneWidget);
    final label = find.byKey(const ValueKey('box-panel-label'));
    final scroll = find
        .ancestor(of: label, matching: find.byType(SingleChildScrollView))
        .first;
    expect(tester.getRect(scroll).contains(tester.getTopLeft(label)), isTrue);
    expect(tester.getCenter(find.text('-')).dy,
        closeTo(tester.getCenter(find.text('M')).dy, .1));
    expect(tester.getCenter(find.text('/')).dy,
        closeTo(tester.getCenter(find.text('M')).dy, .1));
    expect(find.text('Copy'), findsNothing);
    expect(find.byIcon(Icons.mic), findsNothing);
    for (final letter in ['L', 'P']) {
      await tester.ensureVisible(find.text(letter));
      await tester.tap(find.text(letter));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.text('-'));
    await tester.tap(find.text('-'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('1'));
    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    expect(name, 'LP-1');
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.keyboardType, TextInputType.none);
    expect(field.style!.color, Colors.white);
    await tester.ensureVisible(find.byIcon(Icons.check_circle));
    await tester.tap(find.byIcon(Icons.check_circle));
    await tester.pumpAndSettle();
    expect(find.byType(AlphaInputKeypad), findsNothing);
    expect(name, 'LP-1');
    expect(tester.takeException(), isNull);
  });
}

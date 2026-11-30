import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/pipe_and_box_fill.dart' as p;
import 'package:pipe_and_wire_clean/feeder_calculator.dart' as f;

void main() {
  for (final feeder in [false, true]) {
    testWidgets('${feeder ? 'Feeder' : 'Pipe Fill'} CC reopens and edits existing neutrals without adding wires', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(home: feeder
          ? const f.UnifiedFeederCalculator() : const p.PipeAndBoxFill()));
      await tester.pump(const Duration(milliseconds: 600));
      Future<void> tick() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }
      dynamic widgetNamed(String type) => tester.widget(find.byWidgetPredicate(
        (widget) => widget.runtimeType.toString() == type));
      dynamic dropdown(String hint) => tester.widget(find.byWidgetPredicate(
        (widget) => widget.runtimeType.toString() == '_StyledDropdown' && (widget as dynamic).hint == hint));
      Finder stepper(String label) => find.byWidgetPredicate((widget) =>
        widget.runtimeType.toString() == '_WireStepper' && (widget as dynamic).label == label);
      int count(String label) => (tester.widget(stepper(label)) as dynamic).count as int;
      Future<void> add(String label) async {
        await tester.tap(find.descendant(of: stepper(label), matching: find.byIcon(Icons.add)));
        await tick();
      }
      // Populate through the real picker callbacks; exercise CC with actual taps.
      await tester.tap(find.text('Pipe Size'));
      await tick();
      widgetNamed('_PipeSelectionGrid').onSelect('1', feeder ? f.PipeType.emt : p.PipeType.emt);
      await tick();
      dropdown('Box Size').onChanged('4s');
      await tick();
      await tester.tap(find.text('Wire Size'));
      await tick();
      widgetNamed('_WireSelectionGrid').onSelect('12 AWG',
        feeder ? f.ConductorMaterial.copper : p.ConductorMaterial.copper);
      await tick();
      dropdown('Insulation').onChanged('THHN');
      await tick();
      await add('H');
      await add('H');
      await add('N');
      expect(count('N'), 1);
      expect(find.byType(AlertDialog), findsNothing);
      await add('N');
      expect(count('N'), 2);
      await add('G');
      await add('G');
      expect(count('G'), 2);
      for (final remaining in [1, 0, 0]) {
        await tester.tap(find.descendant(of: stepper('G'), matching: find.byIcon(Icons.remove)));
        await tick();
        expect(count('G'), remaining);
        expect(count('H'), 2);
        expect(count('N'), 2);
      }
      expect(find.text('Bundle Factor: 80%'), findsOneWidget);
      final cc = find.byKey(const ValueKey('neutral-cc-button'));
      expect(cc.hitTestable(), findsOneWidget);
      await tester.tap(cc);
      await tick();
      expect(find.text('Neutral settings'), findsOneWidget);
      expect(find.textContaining('Shared does not automatically'), findsOneWidget);
      expect(find.text('Shared Neutral (MWBC)'), findsNothing);
      expect(find.byIcon(Icons.radio_button_checked), findsNothing);
      Future<void> edit(String key) async {
        final control = find.byKey(ValueKey(key));
        await tester.ensureVisible(control);
        await tick();
        await tester.tap(control);
        await tick();
      }
      bool existing(int index) => tester.widget<SwitchListTile>(
        find.byKey(ValueKey('neutral-existing-$index'))).value;
      expect(existing(0), isTrue);
      expect(existing(1), isTrue);
      // Cancel discards both a changed default and an individual wire edit.
      await edit('neutral-next-shared');
      await edit('neutral-existing-0');
      await tester.tap(find.text('Cancel'));
      await tick();
      expect(count('N'), 2);
      expect(find.text('Bundle Factor: 80%'), findsOneWidget);
      await tester.tap(cc);
      await tick();
      expect(existing(0), isTrue);
      expect(existing(1), isTrue);
      // Changing the next-wire default must not rewrite existing neutrals.
      await edit('neutral-next-shared');
      await tester.tap(find.byKey(const ValueKey('neutral-settings-save')));
      await tick();
      expect(count('N'), 2);
      expect(find.text('Bundle Factor: 80%'), findsOneWidget);
      await add('N');
      expect(count('N'), 3);
      expect(find.text('Bundle Factor: 80%'), findsOneWidget);
      await tester.tap(cc);
      await tick();
      expect([existing(0), existing(1), existing(2)], [true, true, false]);
      await edit('neutral-existing-0');
      await tester.tap(find.byKey(const ValueKey('neutral-settings-save')));
      await tick();
      expect(count('N'), 3);
      expect(count('H'), 2);
      expect(find.text('Bundle Factor: 100%'), findsOneWidget);
      await tester.tap(cc);
      await tick();
      expect([existing(0), existing(1), existing(2)], [false, true, false]);
      await edit('neutral-existing-2');
      await tester.tap(find.byKey(const ValueKey('neutral-settings-save')));
      await tick();
      expect(count('N'), 3);
      expect(count('H'), 2);
      expect(find.text('Bundle Factor: 80%'), findsOneWidget);
      if (!feeder) {
        await tester.ensureVisible(find.text('VOLTAGE DROP'));
        await tick();
        await tester.tap(find.text('VOLTAGE DROP'));
        await tick();
        final panel = tester.getRect(find.byKey(const ValueKey('voltage-drop-panel')));
        final load = find.byKey(const ValueKey('voltage-drop-Load-wheel'));
        expect(load.hitTestable(), findsOneWidget);
        expect(tester.getRect(load).bottom, lessThanOrEqualTo(panel.bottom));
        expect(cc.hitTestable(), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    });
  }
}

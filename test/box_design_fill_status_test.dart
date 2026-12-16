import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/pipe_and_box_fill.dart';
import 'package:pipe_and_wire_clean/box_conductor_uses.dart';
import 'package:pipe_and_wire_clean/box_interior_view.dart';
import 'package:pipe_and_wire_clean/box_fill_status.dart';

void main() {
  test('box color cues begin at 70 and 90 percent', () {
    expect(boxFillStatusColor(69.99), Colors.green);
    expect(boxFillStatusColor(70), Colors.yellow);
    expect(boxFillStatusColor(89.99), Colors.yellow);
    expect(boxFillStatusColor(90), const Color(0xFFE53935));
    expect(boxFillStatusColor(100), const Color(0xFFE53935));
  });
  testWidgets('Box Design status updates live as allowances and capacity change', (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: PipeAndBoxFill()));
    Future<void> tick() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
    }
    dynamic named(String type) => tester.widget(find.byWidgetPredicate((w) => w.runtimeType.toString() == type));
    dynamic dropdown(String hint) => tester.widget(find.byWidgetPredicate((w) =>
      w.runtimeType.toString() == '_StyledDropdown' && (w as dynamic).hint == hint));
    await tick();
    await tester.tap(find.text('Pipe Size'));
    await tick();
    named('_PipeSelectionGrid').onSelect('1', PipeType.emt);
    await tick();
    dropdown('Box Size').onChanged('4s');
    await tick();
    await tester.tap(find.text('Wire Size'));
    await tick();
    named('_WireSelectionGrid').onSelect('12 AWG', ConductorMaterial.copper);
    await tick();
    dropdown('Insulation').onChanged('THHN');
    await tick();
    final hot = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_WireStepper' && (w as dynamic).label == 'H');
    for (var i = 0; i < 9; i++) {
      await tester.tap(find.descendant(of: hot, matching: find.byIcon(Icons.add)));
      await tick();
    }
    await tester.tap(find.byWidgetPredicate((w) => w is Hero && w.tag == 'box-hero'));
    await tick();
    final card = find.byKey(const ValueKey('box-design-status-card'));
    expect(find.byKey(const ValueKey('box-pull-through-section')), findsNothing);
    BoxDecoration decoration() => tester.widget<AnimatedContainer>(card).decoration! as BoxDecoration;
    Color border() => (decoration().border! as Border).top.color;
    Color? readingColor() => tester.widget<Text>(
      find.byKey(const ValueKey('box-design-fill-reading'))).style?.color;
    // 20.25 / 21 cubic inches: near capacity, then a ring adds room.
    expect(border(), Colors.green);
    expect(readingColor(), const Color(0xFFE53935));
    expect(find.text('96.4% full'), findsOneWidget);
    expect(named('_BoxUIDetailView').results['isBoxFillViolation'], isFalse);
    expect(find.ancestor(of: find.byKey(const ValueKey('box-design-tips')),
      matching: find.byKey(const ValueKey('box-design-status-card'))), findsNothing);
    expect(tester.getRect(find.byKey(const ValueKey('box-design-tips'))).top,
      greaterThanOrEqualTo(tester.getRect(card).bottom));
    expect((decoration().gradient! as LinearGradient).begin, Alignment.bottomRight);
    expect((decoration().gradient! as LinearGradient).end, Alignment.topLeft);
    BoxDecoration summaryDecoration() => tester.widget<Container>(
      find.byKey(const ValueKey('box-design-summary-card'))).decoration! as BoxDecoration;
    final neutralSummary = summaryDecoration();
    expect((neutralSummary.border! as Border).top.color, const Color(0xFF484848));
    expect(neutralSummary.gradient!.colors, const [Color(0xFF242424), Color(0xFF181818)]);
    dropdown('Select Ring').onChanged('1/2"');
    await tick();
    expect(border(), Colors.green);
    expect(readingColor(), Colors.yellow);
    final deviceRow = find.ancestor(of: find.text('Devices (switches/outlets)'), matching: find.byType(Row)).first;
    final addDevice = find.descendant(of: deviceRow, matching: find.byIcon(Icons.add));
    await tester.ensureVisible(addDevice);
    await tick();
    await tester.tap(addDevice);
    await tick();
    expect(border(), Colors.green);
    expect(readingColor(), const Color(0xFFE53935));
    await tester.tap(find.byKey(const ValueKey('box-design-view-box')));
    await tick();
    final interior = tester.widget<BoxInteriorView>(find.byType(BoxInteriorView));
    final frame = tester.widget<Container>(find.byKey(const ValueKey('box-fixed-frame')));
    expect(((frame.foregroundDecoration as BoxDecoration).border as Border).top.color,
      Colors.green);
    expect(interior.statusColor, const Color(0xFFE53935));
    expect(interior.deviceCount, 1);
    expect(interior.pipes.single.wires.length, 9);
    expect(interior.pipes.single.wires.every((wire) => wire.role == 'H'), isTrue);
    await tester.tap(find.byKey(ValueKey('box-view-pipe-${interior.pipes.single.id}')));
    await tick();
    await tester.tap(find.text('Cancel').last);
    await tick();
    await tester.tap(find.byKey(ValueKey('box-wire-end-${interior.pipes.single.wires.first.id}')));
    await tick();
    await tester.tap(find.byKey(const ValueKey('box-design-view-details')));
    await tick();
    await tester.ensureVisible(addDevice);
    await tick();
    await tester.tap(addDevice);
    await tick();
    expect(border(), Colors.green);
    expect(readingColor(), const Color(0xFFE53935));
    expect(summaryDecoration(), neutralSummary);
    // Long-loop edits update the detail total and survive returning to the dashboard.
    final dynamic detail = named('_BoxUIDetailView');
    final firstWireId = detail.allWires.first.id as String;
    await tester.tap(find.descendant(of: find.byKey(const ValueKey('box-design-tips')),
      matching: find.text('Show tips')));
    await tick();
    final uses = find.text('Long loops / wire details');
    await tester.ensureVisible(uses);
    await tick();
    await tester.tap(uses);
    await tick();
    final use = find.byKey(ValueKey('box-conductor-use-$firstWireId'));
    await tester.scrollUntilVisible(use, 120, scrollable: find.byType(Scrollable).last);
    await tester.tap(use);
    await tick();
    await tester.tap(find.text('Unbroken loop ≥12 inches · 2').last);
    await tick();
    await tester.tap(find.byKey(const ValueKey('box-conductor-uses-save')));
    await tick();
    await tester.tap(find.descendant(of: find.byKey(const ValueKey('box-design-tips')),
      matching: find.text('Hide tips')));
    await tick();
    expect(find.text('31.50 / 26.00 in³'), findsOneWidget);
    expect((detail.allWires.first as Wire).boxUse, BoxConductorUse.longLoop);
    await tester.tap(find.text('Done'));
    await tick();
    // Add a smaller conductor. Its own 2.00 in³ allowance must be used, not 2.25.
    await tester.tap(find.text('12 AWG CU'));
    await tick();
    named('_WireSelectionGrid').onSelect('14 AWG', ConductorMaterial.copper);
    await tick();
    await tester.tap(find.descendant(of: hot, matching: find.byIcon(Icons.add)));
    await tick();
    await tester.tap(find.byWidgetPredicate((w) => w is Hero && w.tag == 'box-hero'));
    await tick();
    expect(named('_BoxUIDetailView').results['conductorVolume'], 24.5);
    expect(find.text('33.50 / 26.00 in³'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 12));
  });
}

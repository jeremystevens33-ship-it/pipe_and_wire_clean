import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/pipe_and_box_fill.dart';
import 'package:pipe_and_wire_clean/box_interior_view.dart';

void main() {
  testWidgets(
      'two-pipe pull-through selector links, cancels and unlinks without changing inventory',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: PipeAndBoxFill()));
    Future<void> tick() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
    }

    dynamic named(String type) => tester.widget(
        find.byWidgetPredicate((w) => w.runtimeType.toString() == type));
    dynamic dropdown(String hint) => tester.widget(find.byWidgetPredicate((w) =>
        w.runtimeType.toString() == '_StyledDropdown' &&
        (w as dynamic).hint == hint));
    final hot = find.byWidgetPredicate((w) =>
        w.runtimeType.toString() == '_WireStepper' &&
        (w as dynamic).label == 'H');
    final box = find.byWidgetPredicate((w) => w is Hero && w.tag == 'box-hero');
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
    await tester
        .tap(find.descendant(of: hot, matching: find.byIcon(Icons.add)));
    await tick();
    await tester
        .tap(find.byWidgetPredicate((w) => w is Hero && w.tag == 'pipe-hero'));
    await tick();
    await tester.tap(find.byKey(const ValueKey('pipe-dashboard-add-target')));
    await tick();
    await tester.tap(find.byKey(const ValueKey('pipe-dashboard-return')));
    await tick();
    if (find.byTooltip('Hide tips').evaluate().isNotEmpty) {
      await tester.tap(find.byTooltip('Hide tips'));
      await tick();
    }
    await tester
        .tap(find.descendant(of: hot, matching: find.byIcon(Icons.add)));
    await tick();
    await tester.ensureVisible(box);
    await tick();
    await tester.tap(box);
    await tick();
    expect(
        find.byKey(const ValueKey('box-pull-through-section')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('box-design-view-box')));
    await tick();
    Future<void> action(String key) async {
      final finder = find.byKey(ValueKey(key));
      await tester.ensureVisible(finder);
      await tick();
      await tester.tap(finder);
      await tick();
    }

    BoxInteriorView interior() =>
        tester.widget<BoxInteriorView>(find.byType(BoxInteriorView));
    final first = interior().pipes.first.wires.single;
    final second = interior().pipes.last.wires.single;
    await action('box-circuit-system');
    await action('box-view-pipe-${interior().pipes.first.id}');
    await action('box-pipe-color-${first.id}');
    expect(find.byTooltip('Black'), findsNothing);
    await tester.tap(find.byTooltip('Brown'));
    await tick();
    await action('box-pipe-setup-save');
    expect(find.byKey(const ValueKey('box-setup-method')), findsNothing);
    await action('box-wire-zoom-in');
    final endpoint = find.byKey(ValueKey('box-wire-end-${first.id}'));
    final location = tester.getCenter(endpoint);
    await action('box-design-view-details');
    expect(
        find.byKey(const ValueKey('box-pull-through-section')), findsNothing);
    await action('box-design-view-box');
    expect(tester.getCenter(endpoint), location);
    await tester.tap(find.text('Fit'));
    await tick();
    expect(find.byKey(const ValueKey('box-setup-method')), findsNothing);
    await action('box-wire-end-${first.id}');
    await action('box-wire-end-${second.id}');
    await action('box-more-actions');
    await tester.tap(find.text('Pass through').last);
    await tick();
    await action('box-connect-through');
    // Preview the new fill immediately, then confirm Done preserves it.
    expect(interior().fillLabel, '2.25 / 21.00 in³');
    await action('box-connections-done');
    expect(interior().fillLabel, '2.25 / 21.00 in³');
    await action('box-wire-end-${first.id}');
    await action('box-wire-end-${second.id}');
    await action('box-splice');
    // Leave without Done, visit Pipe Dashboard, and return: splice draft must survive.
    final spliceKey =
        'box-junction-${([first.id, second.id]..sort()).join('|')}';
    expect(find.byKey(ValueKey(spliceKey)), findsOneWidget);
    expect(named('_BoxUIDetailView').connectionPlan.workingDraft.splices.single,
        {first.id, second.id});
    await tester.pageBack();
    await tick();
    await tester
        .tap(find.byWidgetPredicate((w) => w is Hero && w.tag == 'pipe-hero'));
    await tick();
    await action('pipe-dashboard-return');
    await tester.ensureVisible(box);
    await tick();
    await tester.tap(box);
    await tick();
    expect(find.byKey(ValueKey(spliceKey)), findsOneWidget);
    await action('box-connections-done');
    expect(interior().fillLabel, '4.50 / 21.00 in³');
    await tester.pageBack();
    await tick();
    await tester
        .tap(find.descendant(of: hot, matching: find.byIcon(Icons.add)));
    await tick();
    await tester.tap(box);
    await tick();
    expect(find.byType(BoxInteriorView), findsOneWidget); // Restores Box View.
    expect(interior().pipes.fold<int>(0, (n, p) => n + p.wires.length), 3);
    expect(find.byKey(const ValueKey('box-setup-method')),
        findsNothing); // Still on connections page.
    await action('box-view-reset');
    await tester.tap(find.text('Reset'));
    await tick();
    expect(find.byKey(const ValueKey('box-setup-method')), findsOneWidget);
    expect(interior().pipes.fold<int>(0, (n, p) => n + p.wires.length), 3);
    expect(named('_BoxUIDetailView').connectionPlan.splices, isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 12));
  });
}

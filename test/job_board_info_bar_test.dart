import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/job_board_info_bar.dart';
import 'package:pipe_and_wire_clean/job_board_screen.dart';
import 'package:pipe_and_wire_clean/swirling_help_button.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/collapsible_tips_bar.dart';
import 'package:pipe_and_wire_clean/fraction_calculator_1.dart' as fraction;
import 'package:pipe_and_wire_clean/feet_inch_fraction_calculator.dart' as feet;

void main() {
  testWidgets('Job Board restores getting-started tips when a section closes',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(420, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(const MaterialApp(home: JobBoardScreen()));
    await t.pumpAndSettle();
    String tips() =>
        t.widget<JobBoardInfoBar>(find.byType(JobBoardInfoBar)).text!;
    final general = tips();
    expect(general, contains('Foreman'));
    for (final section in ['2. Job materials', '1. Task list']) {
      final header = find.text(section);
      await t.ensureVisible(header);
      await t.pumpAndSettle();
      await t.tap(header);
      await t.pumpAndSettle();
      expect(tips(), isNot(general));
      await t.ensureVisible(header);
      await t.pumpAndSettle();
      await t.tap(header);
      await t.pumpAndSettle();
      expect(tips(), general);
    }
    expect(find.byType(SwirlingHelpButton), findsOneWidget);
    await t.tap(find.byTooltip('Job Board guide'));
    await t.pumpAndSettle();
    expect(find.textContaining('Send Update'), findsOneWidget);
    expect(find.textContaining('My Assignments'), findsOneWidget);
  });
  testWidgets('shared guidance starts closed, updates live, and reopens closed',
      (t) async {
    Widget app(String text) => MaterialApp(
        home: Scaffold(bottomNavigationBar: JobBoardInfoBar(text: text)));
    await t.pumpWidget(app('First step'));
    expect(find.text('Show tips'), findsOneWidget);
    expect(find.text('First step'), findsNothing);
    final closedHeight = t.getSize(find.byType(JobBoardInfoBar)).height;
    await t.tap(find.byTooltip('Show tips'));
    await t.pump();
    expect(find.text('First step'), findsOneWidget);
    expect(t.getSize(find.byType(JobBoardInfoBar)).height,
        greaterThan(closedHeight));
    await t.pumpWidget(app('Next step'));
    expect(find.text('Next step'), findsOneWidget);
    await t.tap(find.byTooltip('Hide tips'));
    await t.pump();
    expect(find.text('Next step'), findsNothing);
    await t.tap(find.byTooltip('Show tips'));
    await t.pump();
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpWidget(app('Fresh screen'));
    expect(find.text('Show tips'), findsOneWidget);
    expect(find.text('Fresh screen'), findsNothing);
  });

  testWidgets('opening tips does not open another instance', (t) async {
    await t.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: Column(children: [
      CollapsibleTipsBar(text: 'One'),
      CollapsibleTipsBar(text: 'Two'),
    ]))));
    await t.tap(find.byTooltip('Show tips').first);
    await t.pump();
    expect(find.text('One'), findsOneWidget);
    expect(find.text('Two'), findsNothing);
  });

  testWidgets('long guidance scrolls on compact screens with large text',
      (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!),
        home: Scaffold(
            bottomNavigationBar: CollapsibleTipsBar(
                large: true,
                text: List.filled(40, 'Useful guidance.').join(' ') +
                    ' End of tips.'))));
    await t.tap(find.byTooltip('Show tips'));
    await t.pump();
    final scroll = find.descendant(
        of: find.byType(CollapsibleTipsBar), matching: find.byType(Scrollable));
    expect(scroll, findsOneWidget);
    expect(t.state<ScrollableState>(scroll).position.maxScrollExtent,
        greaterThan(0));
    await t.drag(find.byType(SingleChildScrollView), const Offset(0, -200));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Hide tips'));
    await t.pump();
    expect(find.text('Show tips'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  for (final screen in <Widget>[
    const fraction.FractionCalculator(),
    const feet.FeetInchFractionCalculator()
  ]) {
    testWidgets('${screen.runtimeType} uses the shared collapsed guidance',
        (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(MaterialApp(home: screen));
      await t.pump();
      expect(find.byType(CollapsibleTipsBar), findsOneWidget);
      expect(find.text('Show tips'), findsOneWidget);
      final header = find.byTooltip('Show tips');
      await t.ensureVisible(header);
      await t.tap(header);
      await t.pump();
      expect(find.textContaining('Long-press ✓'), findsOneWidget);
      await t.ensureVisible(find.byTooltip('Hide tips'));
      await t.tap(find.byTooltip('Hide tips'));
      await t.pump();
      expect(find.text('Show tips'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/power_equations_solver.dart';
import 'package:pipe_and_wire_clean/job_board_info_bar.dart';
import 'package:pipe_and_wire_clean/keypad_volt_drop.dart';
import 'package:pipe_and_wire_clean/code_sections/motor_calculations_code_screen.dart';

void main() {
  testWidgets(
      'magnified dials and clipped split circle retain calculation paths',
      (t) async {
    SharedPreferences.setMockInitialValues({'job_board_tips_hidden_v1': true});
    t.view.physicalSize = const Size(390, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: false),
            child: child!),
        home: const PowerEquationsSolver(initialGoal: 'Amps')));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(milliseconds: 750));
    final introColor =
        t.widget<JobBoardInfoBar>(find.byType(JobBoardInfoBar)).borderColor;
    for (final wheel in t
        .widgetList<ListWheelScrollView>(find.byType(ListWheelScrollView))) {
      expect(wheel.useMagnifier, isTrue);
      expect(wheel.magnification, greaterThan(1));
      expect(wheel.overAndUnderCenterOpacity, lessThan(.5));
    }
    final circle = find.byKey(const ValueKey('solve-via-circle'));
    final material = t.widget<Material>(circle);
    expect(material.shape, isA<CircleBorder>());
    expect(material.clipBehavior, Clip.antiAlias);
    for (final path in ['Watts', 'HP']) {
      final rect = t.getRect(find.byKey(ValueKey('solve-path-$path')));
      expect(t.getRect(circle).contains(rect.center), isTrue);
      expect(rect.left, greaterThanOrEqualTo(t.getRect(circle).left));
      expect(rect.right, lessThanOrEqualTo(t.getRect(circle).right));
    }
    expect(t.getBottomLeft(find.text('Solve via')).dy,
        lessThan(t.getTopLeft(circle).dy));
    await t.tap(find.byKey(const ValueKey('solve-path-HP')));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('7.3 Amps'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('solve-path-Watts')));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('12.5 Amps'), findsOneWidget);
    expect(
        t
            .widget<JobBoardInfoBar>(find.byType(JobBoardInfoBar))
            .horizontalMargin,
        0);
    await t.pump(const Duration(seconds: 7));
    final settled =
        t.widget<JobBoardInfoBar>(find.byType(JobBoardInfoBar)).borderColor;
    expect(settled, isNot(introColor));
    await t.pump(const Duration(seconds: 2));
    expect(t.widget<JobBoardInfoBar>(find.byType(JobBoardInfoBar)).borderColor,
        settled);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'rounded motor preview gives useful overload status and numeric supported limit',
      (t) async {
    SharedPreferences.setMockInitialValues({'job_board_tips_hidden_v1': true});
    t.view.physicalSize = const Size(390, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
        const MaterialApp(home: PowerEquationsSolver(initialGoal: 'Amps')));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Motor'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Overload: Check setup'), findsOneWidget);
    await t.ensureVisible(find.text('Small motor setup'));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Small motor setup'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Separate device'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Overload: set nameplate amps'), findsOneWidget);
    await t.ensureVisible(find.text('Nameplate amps'));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Nameplate amps'));
    await t.pump(const Duration(seconds: 1));
    t.widget<VoltDropKeypad>(find.byType(VoltDropKeypad)).onConfirm(8);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Overload: 9.20A'), findsOneWidget);
    expect(
        t
            .widget<Text>(find.byKey(const ValueKey('motor-live-overload')))
            .style!
            .color,
        Colors.greenAccent);
    await t.ensureVisible(find.byKey(const ValueKey('motor-control-HP')));
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('See 430.32(B)'), findsNothing);
    final decoration = t
        .widget<Container>(find.byKey(const ValueKey('motor-live-preview')))
        .decoration! as BoxDecoration;
    expect(decoration.borderRadius, BorderRadius.circular(16));
    expect(decoration.border, isNotNull);
    final hp = find.descendant(
        of: find.byKey(const ValueKey('motor-control-HP')),
        matching: find.byType(ListWheelScrollView));
    expect(
        (t.widget<ListWheelScrollView>(hp).childDelegate
                as ListWheelChildBuilderDelegate)
            .childCount,
        9);
    t.widget<ListWheelScrollView>(hp).controller!.jumpTo(34 * 3);
    await t.pump(const Duration(seconds: 1));
    final scroll = find
        .descendant(
            of: find.byKey(const ValueKey('motor-workbench-scroll')),
            matching: find.byType(Scrollable))
        .first;
    await t.scrollUntilVisible(find.text('Nameplate amps'), 140,
        scrollable: scroll);
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Nameplate amps'));
    await t.pump(const Duration(seconds: 1));
    t.widget<VoltDropKeypad>(find.byType(VoltDropKeypad)).onConfirm(10);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Overload: 11.50A'), findsOneWidget);
    expect(find.textContaining('Table FLC 20.0A'), findsOneWidget);
    expect(find.text('OVERLOAD DETAILS'), findsNothing);
    await t.tap(find.text('Nameplate amps'));
    await t.pump(const Duration(seconds: 1));
    t.widget<VoltDropKeypad>(find.byType(VoltDropKeypad)).onConfirm(10.25);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Overload: 11.79A'), findsOneWidget);
    final nameplate = find.descendant(
        of: find.byKey(const ValueKey('motor-control-Nameplate amps')),
        matching: find.byType(ListWheelScrollView));
    final dial = t.widget<ListWheelScrollView>(nameplate);
    expect((dial.controller! as FixedExtentScrollController).selectedItem, 21);
    dial.controller!.jumpTo(0);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Overload: set nameplate amps'), findsOneWidget);
    dial.controller!.jumpTo(dial.itemExtent *
        20); // 10 A; the exact custom option remains in the list.
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Overload: 11.50A'), findsOneWidget);
    await t.ensureVisible(find.text('Temp. rise'));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Temp. rise'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Overload: 12.50A'), findsOneWidget);
    expect(find.textContaining('Table FLC 20.0A'), findsOneWidget);
    await t.ensureVisible(find.text('Show Work'));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Show Work'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    final work =
        t.widget<Text>(find.byKey(const ValueKey('motor-show-work'))).data!;
    expect(work, contains('20 A × 125% = 25 A'));
    expect(work, contains('20 A × 250% = 50 A'));
    expect(work, contains('10 A nameplate × 125% = 12.5 A'));
    await t.tap(find.byTooltip('Close math'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.byIcon(Icons.info_outline));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('not a fuse or a separate overload device'),
        findsOneWidget);
    await t.tap(find.text('OK'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.ensureVisible(find.text('Load phase'));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Load phase'));
    await t.pump(const Duration(seconds: 1));
    final threeHP = t.widget<ListWheelScrollView>(find.descendant(
        of: find.byKey(const ValueKey('motor-control-HP')),
        matching: find.byType(ListWheelScrollView)));
    expect((threeHP.childDelegate as ListWheelChildBuilderDelegate).childCount,
        11);
    threeHP.controller!.jumpTo(34 * 10);
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('Table FLC 59.4A'), findsOneWidget);
    await t.tap(find.text('Load phase'));
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('Table FLC 55.0A'), findsOneWidget);
    final singleVolts = t.widget<ListWheelScrollView>(find.descendant(
        of: find.byKey(const ValueKey('motor-control-Volts')),
        matching: find.byType(ListWheelScrollView)));
    expect(
        (singleVolts.childDelegate as ListWheelChildBuilderDelegate).childCount,
        3);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Motor table presets adjusted'), findsOneWidget);
    await t.tap(find.text('NEC'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(MotorCalculationsCodeScreen), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}

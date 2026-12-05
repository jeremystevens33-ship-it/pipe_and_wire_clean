import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/ohms_workbench.dart';
import 'package:pipe_and_wire_clean/keypad_volt_drop.dart';
import 'package:pipe_and_wire_clean/power_equations_solver.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/job_board_info_bar.dart';

void main() {
  testWidgets('direct input selection, pulse and optional exact entry',
      (t) async {
    await t.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: false),
            child: child!),
        home: const Scaffold(body: OhmsWorkbench())));
    await t.pump();
    expect(find.text('? W'), findsOneWidget);
    final face = find.byKey(const ValueKey('ohms-face-volts'));
    final first =
        (t.widget<Container>(face).decoration! as BoxDecoration).border;
    await t.pump(const Duration(milliseconds: 650));
    expect((t.widget<Container>(face).decoration! as BoxDecoration).border,
        isNot(first));
    await t.tap(face);
    await t.pump();
    await t.ensureVisible(find.byKey(const ValueKey('ohms-face-ohms')));
    await t.tap(find.byKey(const ValueKey('ohms-face-ohms')));
    await t.pump();
    expect(find.text('1200 W'), findsOneWidget);
    expect(find.byType(VoltDropKeypad), findsNothing);
    expect(find.byType(ListWheelScrollView), findsNWidgets(2));
    await t.tap(find.byKey(const ValueKey('ohms-edit-ohms')));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    t.widget<VoltDropKeypad>(find.byType(VoltDropKeypad)).onConfirm(0);
    await t.pump();
    expect(find.byType(VoltDropKeypad), findsOneWidget);
    t.widget<VoltDropKeypad>(find.byType(VoltDropKeypad)).onConfirm(5);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('2880 W'), findsOneWidget);
    await t.ensureVisible(find.byKey(const ValueKey('ohms-face-amps')));
    await t.tap(find.byKey(const ValueKey('ohms-face-amps')));
    await t.pump();
    expect(find.byKey(const ValueKey('ohms-wheel-volts')), findsNothing);
    expect(find.byKey(const ValueKey('ohms-wheel-amps')), findsOneWidget);
    expect(find.byType(VoltDropKeypad), findsNothing);
    await t.tap(find.byKey(const ValueKey('ohms-solve-amps')));
    await t.pump();
    expect(find.text('? A'), findsOneWidget);
    expect(find.byType(ListWheelScrollView), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
      'Power Hub starts in combined workbench and retains it across Motor',
      (t) async {
    t.view.physicalSize = const Size(390, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'job_board_tips_hidden_v1': true});
    await t.runAsync(() async {
      final font = File('C:/Windows/Fonts/segoeui.ttf');
      await (FontLoader('WorkbenchPreview')
            ..addFont(
                Future.value(ByteData.sublistView(await font.readAsBytes()))))
          .load();
    });
    await t.pumpWidget(MaterialApp(
        theme: ThemeData.dark().copyWith(
            textTheme: ThemeData.dark()
                .textTheme
                .apply(fontFamily: 'WorkbenchPreview')),
        home: const PowerEquationsSolver()));
    await t.pump();
    expect(find.byKey(const ValueKey('ohms-solve-circle')), findsOneWidget);
    final center = t.getCenter(find.byKey(const ValueKey('ohms-solve-circle')));
    final top = t.getCenter(find.byKey(const ValueKey('ohms-solve-volts')));
    final left = t.getCenter(find.byKey(const ValueKey('ohms-solve-amps')));
    final right = t.getCenter(find.byKey(const ValueKey('ohms-solve-watts')));
    final bottom = t.getCenter(find.byKey(const ValueKey('ohms-solve-ohms')));
    expect(top.dy, lessThan(center.dy));
    expect(top.dx, closeTo(center.dx, 1));
    expect(left.dx, lessThan(center.dx));
    expect(left.dy, closeTo(center.dy, 1));
    expect(right.dx, greaterThan(center.dx));
    expect(right.dy, closeTo(center.dy, 1));
    expect(bottom.dy, greaterThan(center.dy));
    expect(bottom.dx, closeTo(center.dx, 1));
    expect(t.getBottomLeft(find.byKey(const ValueKey('ohms-result'))).dy,
        lessThanOrEqualTo(t.getTopLeft(find.byType(JobBoardInfoBar)).dy));
    await t.pump();
    expect(t.widget<JobBoardInfoBar>(find.byType(JobBoardInfoBar)).text,
        contains('DC: enter two known'));
    expect(t.widget<JobBoardInfoBar>(find.byType(JobBoardInfoBar)).text,
        startsWith('1. Choose the answer'));
    expect(t.widget<JobBoardInfoBar>(find.byType(JobBoardInfoBar)).text,
        contains('Tap TWO other circles'));
    await t.tap(find.byKey(const ValueKey('ohms-mode-acSingle')));
    await t.pump();
    await t.pump();
    expect(t.widget<JobBoardInfoBar>(find.byType(JobBoardInfoBar)).text,
        contains('Single-phase load:'));
    await t.tap(find.byKey(const ValueKey('ohms-mode-acThree')));
    await t.pump();
    await t.pump();
    expect(find.text('Load phase'), findsOneWidget);
    expect(find.text('Line-to-line volts'), findsOneWidget);
    expect(find.text('Load connection—for impedance'), findsNothing);
    expect(t.widget<JobBoardInfoBar>(find.byType(JobBoardInfoBar)).text,
        contains('Wye is the load connection'));
    await t.ensureVisible(find.byKey(const ValueKey('ohms-load-connection')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('ohms-load-connection')));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Delta load'));
    await t.pump();
    await t.pump();
    expect(t.widget<JobBoardInfoBar>(find.byType(JobBoardInfoBar)).text,
        contains('Delta is the load connection'));
    await t.ensureVisible(find.byKey(const ValueKey('ohms-mode-acSingle')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('ohms-mode-acSingle')));
    await t.pump();
    await t.pump();
    await t.tap(find.text('Motor'));
    await t.pump();
    expect(find.byKey(const ValueKey('motor-live-preview')), findsOneWidget);
    await t.tap(find.text("Ohm's Law"));
    await t.pump();
    // AC controls must survive visiting Motor; compact screens omit the subtitle.
    expect(find.byKey(const ValueKey('ohms-pf-wheel')), findsOneWidget);
    expect(find.byType(PageView), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
  for (final spec in [
    (const Size(390, 800), 1.0),
    (const Size(320, 568), 1.5)
  ]) {
    testWidgets('DC/AC workbench interactions and layout ${spec.$1} ${spec.$2}',
        (t) async {
      t.view.physicalSize = spec.$1;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.runAsync(() async {
        final font = File('C:/Windows/Fonts/segoeui.ttf');
        if (font.existsSync())
          await (FontLoader('WorkbenchPreview')
                ..addFont(Future.value(
                    ByteData.sublistView(await font.readAsBytes()))))
              .load();
        await (FontLoader('MaterialIcons')
              ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
            .load();
      });
      final capture = GlobalKey();
      await t.pumpWidget(MaterialApp(
          theme: ThemeData.dark().copyWith(
              textTheme: ThemeData.dark()
                  .textTheme
                  .apply(fontFamily: 'WorkbenchPreview')),
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(spec.$2)),
              child: child!),
          home: RepaintBoundary(
              key: capture,
              child: const Scaffold(body: SafeArea(child: OhmsWorkbench())))));
      await t.pump();
      await t.tap(find.byKey(const ValueKey('ohms-face-volts')));
      await t.pump();
      await t.tap(find.byKey(const ValueKey('ohms-face-amps')));
      await t.pump();
      expect(find.text('1200 W'), findsOneWidget);
      expect(find.byType(ListWheelScrollView), findsNWidgets(2));
      final circle =
          t.widget<Material>(find.byKey(const ValueKey('ohms-solve-circle')));
      expect(circle.shape, isA<CircleBorder>());
      expect(circle.clipBehavior, Clip.antiAlias);
      await t.tap(find.byKey(const ValueKey('ohms-mode-acThree')));
      await t.pump();
      expect(find.text('Wye load'), findsOneWidget);
      expect(find.text('Line-to-line volts'), findsOneWidget);
      final volts = find.byKey(const ValueKey('ohms-bubble-volts'));
      await t.ensureVisible(volts);
      await t.pump();
      await t.tap(find.byKey(const ValueKey('ohms-edit-volts')));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(TextField), findsNothing);
      t.widget<VoltDropKeypad>(find.byType(VoltDropKeypad)).onConfirm(208);
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      final pf = find.byKey(const ValueKey('ohms-pf-wheel'));
      await t.ensureVisible(pf);
      await t.pump();
      t
          .widget<ListWheelScrollView>(find.descendant(
              of: pf, matching: find.byType(ListWheelScrollView)))
          .controller!
          .jumpTo(30 * 7);
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('2882 W'), findsOneWidget);
      expect(find.text('Show Work').hitTestable(), findsOneWidget);
      expect(find.byKey(const ValueKey('ohms-result')).hitTestable(),
          findsOneWidget);
      await t.ensureVisible(find.byKey(const ValueKey('ohms-load-connection')));
      await t.pump();
      await t.tap(find.byKey(const ValueKey('ohms-load-connection')));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text('Delta load'));
      await t.pump();
      expect(find.text('2882 W'), findsOneWidget);
      expect(find.text('36'), findsOneWidget);
      await t.ensureVisible(find.byKey(const ValueKey('ohms-solve-volts')));
      await t.pump();
      await t.tap(find.byKey(const ValueKey('ohms-solve-volts')));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(VoltDropKeypad), findsNothing);
      await t.ensureVisible(find.byKey(const ValueKey('ohms-face-amps')));
      await t.pump();
      await t.tap(find.byKey(const ValueKey('ohms-face-amps')));
      await t.pump();
      await t.ensureVisible(find.byKey(const ValueKey('ohms-face-watts')));
      await t.pump();
      await t.tap(find.byKey(const ValueKey('ohms-face-watts')));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('208 V'), findsOneWidget);
      await t.ensureVisible(find.text('Show Work'));
      await t.pump();
      await t.tap(find.text('Show Work'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text("Ohm's Law • Show Work"), findsOneWidget);
      expect(find.text('1. Known inputs'), findsOneWidget);
      expect(find.text('2. Formulas and your values'), findsOneWidget);
      expect(find.textContaining('k ='), findsNothing);
      expect(find.textContaining('I = P'), findsNothing);
      expect(find.textContaining('V = P ÷'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.tap(find.byTooltip('Close math'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Hide Work'), findsNothing);
      if (spec.$2 == 1) {
        await t.ensureVisible(find.byKey(const ValueKey('ohms-mode-acThree')));
        await t.pump();
        await t.runAsync(() async {
          final boundary = capture.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('build/power_preview_qa/combined.png');
          file.parent.createSync(recursive: true);
          file.writeAsBytesSync(data!.buffer.asUint8List());
          image.dispose();
        });
      }
      await t.pumpWidget(const SizedBox());
    });
  }
}

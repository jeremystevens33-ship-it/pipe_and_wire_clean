import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/power_equations_solver.dart';

void main() {
  for (final spec in [
    (const Size(390, 800), 1.0),
    (const Size(320, 568), 1.5),
    (const Size(640, 360), 1.0),
  ]) {
    testWidgets('motor controls and preview fit ${spec.$1} text ${spec.$2}',
        (t) async {
      SharedPreferences.setMockInitialValues(
          {'job_board_tips_hidden_v1': true});
      t.view.physicalSize = const Size(430, 932);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.runAsync(() async {
        final font = File('C:/Windows/Fonts/segoeui.ttf');
        if (font.existsSync()) {
          await (FontLoader('MotorPreview')
                ..addFont(Future.value(
                    ByteData.sublistView(await font.readAsBytes()))))
              .load();
        }
        await (FontLoader('MaterialIcons')
              ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
            .load();
      });
      var scale = 1.0;
      await t.pumpWidget(MaterialApp(
        theme: ThemeData.dark().copyWith(
            textTheme:
                ThemeData.dark().textTheme.apply(fontFamily: 'MotorPreview')),
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: RepaintBoundary(key: const ValueKey('capture'), child: child!)),
        home: const PowerEquationsSolver(initialGoal: 'Amps'),
      ));
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text('Motor'));
      await t.pump(const Duration(seconds: 1));
      scale = spec.$2;
      t.view.physicalSize = spec.$1;
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Solve via'), findsNothing);
      expect(find.textContaining('LIVE MOTOR PREVIEW'), findsOneWidget);
      final summary = find.byKey(const ValueKey('motor-live-preview'));
      final scroll = find
          .descendant(
              of: find.byKey(const ValueKey('motor-workbench-scroll')),
              matching: find.byType(Scrollable))
          .first;
      final before = t.getTopLeft(summary);
      final pinned = find
          .descendant(
              of: find.byKey(const ValueKey('motor-workbench-scroll')),
              matching: summary)
          .evaluate()
          .isEmpty;
      if (spec.$1 == const Size(390, 800)) expect(pinned, isTrue);
      await t.scrollUntilVisible(
          find.byKey(const ValueKey('motor-control-HP')), 100,
          scrollable: scroll);
      await t.pump(const Duration(seconds: 1));
      final wheel = find.descendant(
          of: find.byKey(const ValueKey('motor-control-HP')),
          matching: find.byType(ListWheelScrollView));
      t
          .widget<ListWheelScrollView>(wheel)
          .controller!
          .jumpTo(t.widget<ListWheelScrollView>(wheel).itemExtent * 3);
      await t.pump(const Duration(seconds: 1));
      if (!pinned) {
        t.state<ScrollableState>(scroll).position.jumpTo(0);
        await t.pump(const Duration(seconds: 1));
      }
      expect(find.textContaining('Table FLC 20.0A'), findsOneWidget);
      expect(find.text('25.0A'), findsWidgets);
      expect(find.text('50A'), findsWidgets);
      expect(find.text('23.0A'), findsWidgets);
      if (spec.$1 == const Size(390, 800)) {
        final boundary = t.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('capture')));
        await t.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          Directory('build/motor_preview_qa').createSync(recursive: true);
          File('build/motor_preview_qa/portrait.png')
              .writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      if (!pinned) {
        // A gesture through the middle of this short viewport hits a live dial.
        // Move the page without changing the equipment selection under test.
        final position = t.state<ScrollableState>(scroll).position;
        while (find.text('Nameplate amps').evaluate().isEmpty &&
            position.pixels < position.maxScrollExtent) {
          position.jumpTo(
              (position.pixels + 60).clamp(0, position.maxScrollExtent));
          await t.pump(const Duration(milliseconds: 100));
        }
        await t.ensureVisible(find.text('Nameplate amps'));
      } else {
        await t.scrollUntilVisible(find.text('Nameplate amps'), 180,
            scrollable: scroll);
      }
      await t.pump(const Duration(seconds: 1));
      if (pinned) {
        expect(t.getTopLeft(summary), before);
        expect(summary.hitTestable(), findsOneWidget);
      }
      if (!pinned) {
        final position = t.state<ScrollableState>(scroll).position;
        while (find.text('MOTOR CIRCUIT PREVIEW').evaluate().isEmpty &&
            position.pixels < position.maxScrollExtent) {
          position.jumpTo(
              (position.pixels + 60).clamp(0, position.maxScrollExtent));
          await t.pump(const Duration(milliseconds: 100));
        }
        await t.ensureVisible(find.text('MOTOR CIRCUIT PREVIEW'));
      } else {
        await t.scrollUntilVisible(find.text('MOTOR CIRCUIT PREVIEW'), 180,
            scrollable: scroll);
      }
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Inverse Time Breaker'), findsOneWidget);
      t.state<ScrollableState>(scroll).position.jumpTo(0);
      await t.pump(const Duration(seconds: 1));
      await t.scrollUntilVisible(find.text('Show Work'), 100, scrollable: scroll);
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text('Show Work'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byKey(const ValueKey('motor-show-work')), findsOneWidget);
      expect(find.byTooltip('Close math').hitTestable(), findsOneWidget);
      if (spec.$1 == const Size(390, 800)) {
        await t.runAsync(() async {
          final boundary = t.renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('capture')));
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File('build/motor_preview_qa/show_work.png')
              .writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      await t.tap(find.byTooltip('Close math'));
      await t.pump(const Duration(seconds: 1));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}

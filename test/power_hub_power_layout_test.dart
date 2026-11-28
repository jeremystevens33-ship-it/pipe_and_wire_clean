import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/power_equations_solver.dart';
import 'package:pipe_and_wire_clean/keypad_volt_drop.dart';

void main() {
  for (final spec in [
    (const Size(390, 800), 1.0),
    (const Size(320, 568), 1.5)
  ]) {
    testWidgets('Power layouts and app keypad at ${spec.$1} text ${spec.$2}',
        (t) async {
      SharedPreferences.setMockInitialValues(
          {'job_board_tips_hidden_v1': true});
      t.view.physicalSize = spec.$1;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final capture = GlobalKey();
      await t.runAsync(() async {
        final font = File('C:/Windows/Fonts/segoeui.ttf');
        if (font.existsSync()) {
          await (FontLoader('PowerPreview')
                ..addFont(Future.value(
                    ByteData.sublistView(await font.readAsBytes()))))
              .load();
        }
        await (FontLoader('MaterialIcons')
              ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
            .load();
      });
      await t.pumpWidget(MaterialApp(
          theme: ThemeData.dark().copyWith(
              textTheme:
                  ThemeData.dark().textTheme.apply(fontFamily: 'PowerPreview')),
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(spec.$2)),
              child: child!),
          home: RepaintBoundary(
              key: capture,
              child: const PowerEquationsSolver(initialGoal: 'Amps'))));
      await t.pump(const Duration(seconds: 1));
      final watts = find.byKey(const ValueKey('power-control-Watts'));
      await t.ensureVisible(watts);
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.descendant(of: watts, matching: find.text('Watts')));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(VoltDropKeypad), findsOneWidget);
      t.widget<VoltDropKeypad>(find.byType(VoltDropKeypad)).onConfirm(2400);
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('20.0 Amps'), findsOneWidget);
      for (final goal in ['Volts', 'Watts', 'HP']) {
        await t.pumpWidget(MaterialApp(
            home: RepaintBoundary(
                key: capture,
                child: PowerEquationsSolver(
                    key: ValueKey(goal), initialGoal: goal))));
        await t.pump();
        await t.pump(const Duration(seconds: 1));
        final pf = find.byKey(const ValueKey('power-control-P.F.'));
        final amps = find.byKey(const ValueKey('power-control-Amps'));
        expect(t.getRect(pf).overlaps(t.getRect(amps)), isFalse);
        if (goal == 'Volts') {
          expect(t.getRect(pf).overlaps(t.getRect(watts)), isFalse);
        }
        if (goal == 'HP') {
          final eff = find.byKey(const ValueKey('power-control-Eff.'));
          expect(t.getRect(pf).overlaps(t.getRect(eff)), isFalse);
          expect(t.getTopLeft(pf).dy, t.getTopLeft(eff).dy);
        }
        expect(t.takeException(), isNull);
      }
      if (spec.$2 == 1) {
        await t.runAsync(() async {
          final boundary = capture.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('build/power_preview_qa/hp.png');
          file.parent.createSync(recursive: true);
          file.writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      await t.pumpWidget(const SizedBox());
    });
  }
}

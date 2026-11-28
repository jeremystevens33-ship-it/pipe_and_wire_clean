import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/power_equations_solver.dart';

void main() {
  for (final size in [const Size(390, 800), const Size(320, 568)]) {
    testWidgets('three main tabs and embedded AC navigation at $size',
        (t) async {
      SharedPreferences.setMockInitialValues(
          {'job_board_tips_hidden_v1': true});
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.runAsync(() async {
        final font = File('C:/Windows/Fonts/segoeui.ttf');
        await (FontLoader('NavigationPreview')
              ..addFont(
                  Future.value(ByteData.sublistView(await font.readAsBytes()))))
            .load();
      });
      await t.pumpWidget(MaterialApp(
          theme: ThemeData.dark().copyWith(
              textTheme: ThemeData.dark()
                  .textTheme
                  .apply(fontFamily: 'NavigationPreview')),
          home: const PowerEquationsSolver()));
      await t.pump();
      expect(find.text('HP'), findsNothing);
      expect(find.text('kVA'), findsNothing);
      expect(find.byTooltip('More calculations'), findsNothing);
      expect(find.byType(PageView), findsNothing);
      await t.tap(find.text('AC Lab'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(PageView), findsOneWidget);
      expect(find.text('Z'), findsOneWidget);
      await t.tap(find.text('S'));
      await t.pump();
      expect(find.text('COMING SOON'), findsOneWidget);
      await t.tap(find.text('AC Lab'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text('C'));
      await t.pump();
      expect(find.text('CAPACITANCE (C)'), findsOneWidget);
      await t.tap(find.text('Motor'));
      await t.pump();
      expect(find.byKey(const ValueKey('motor-live-preview')), findsOneWidget);
      expect(find.byType(PageView), findsNothing);
      await t.tap(find.text("Ohm's Law"));
      await t.pump();
      expect(find.byKey(const ValueKey('ohms-solve-circle')), findsOneWidget);
      expect(find.text('Show tips'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}

import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/power_equations_solver.dart';

void main() {
  for (final size in [
    const Size(390, 800),
    const Size(320, 568),
    const Size(640, 360)
  ]) {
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
      Future<void> capture(String name) async {
        await t.runAsync(() async {
          final boundary = t.renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('ac-capture')));
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          Directory('build/power_preview_qa').createSync(recursive: true);
          File('build/power_preview_qa/$name.png')
              .writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await t.pumpWidget(RepaintBoundary(
          key: const ValueKey('ac-capture'),
          child: MaterialApp(
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                      padding: size.width == 390
                          ? const EdgeInsets.only(top: 47, bottom: 34)
                          : EdgeInsets.zero,
                      textScaler:
                          TextScaler.linear(size.width == 320 ? 1.5 : 1)),
                  child: child!),
              theme: ThemeData.dark().copyWith(
                  textTheme: ThemeData.dark()
                      .textTheme
                      .apply(fontFamily: 'NavigationPreview')),
              home: const PowerEquationsSolver())));
      await t.pump();
      if (size.width == 390) {
        await t.pump(const Duration(seconds: 1));
        final tips = t.getRect(find.text('Show tips'));
        final work = t.getRect(find.text('Show Work'));
        final result = t.getRect(find.byKey(const ValueKey('ohms-result')));
        expect(tips.bottom, lessThan(size.height - 34 - 8));
        expect(work.bottom, lessThan(tips.top));
        expect(result.right, lessThan(work.left));
        expect(result.bottom, lessThan(tips.top));
        final scroll =
            t.getRect(find.byKey(const ValueKey('ohms-workbench-scroll')));
        final ohms = t.getRect(find.byKey(const ValueKey('ohms-bubble-ohms')));
        await capture('ohms_iphone_safe_area');
        expect(ohms.bottom, lessThanOrEqualTo(scroll.bottom));
      }
      expect(find.text('HP'), findsNothing);
      expect(find.text('kVA'), findsNothing);
      expect(find.byTooltip('More calculations'), findsNothing);
      expect(find.byType(PageView), findsNothing);
      await t.tap(find.text('AC Lab'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(PageView), findsNothing);
      expect(find.text('Impedance · Z'), findsOneWidget);
      expect(find.text('Coming Soon'), findsNothing);
      final choiceSize = t.getSize(find.byKey(const ValueKey('ac-tool-Z')));
      for (final tool in ['X', 'L', 'C', 'f']) {
        expect(t.getSize(find.byKey(ValueKey('ac-tool-$tool'))), choiceSize);
      }
      expect(find.byKey(const ValueKey('ac-result')).hitTestable(),
          findsOneWidget);
      if (size.width == 390) await capture('ac_lab');
      await t.ensureVisible(find.byKey(const ValueKey('ac-tool-C')));
      await t.pump(const Duration(seconds: 1));
      if (size.width == 640) await capture('ac_landscape');
      await t.tap(find.byKey(const ValueKey('ac-tool-C')));
      await t.pump();
      expect(find.text('CAPACITANCE (C)'), findsOneWidget);
      await t.tap(find.text('Show Work'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byKey(const ValueKey('ac-show-work')), findsOneWidget);
      if (size.width == 390) await capture('ac_lab_work');
      expect(
          find.textContaining('Multiply farads by 1,000,000'), findsOneWidget);
      await t.tap(find.byTooltip('Close math'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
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

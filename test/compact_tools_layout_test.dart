import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/power_equations_solver.dart';
import 'package:pipe_and_wire_clean/reference_hub.dart';

void main() {
  testWidgets(
      'iPhone reference frame and initial AC console clear pinned controls',
      (t) async {
    SharedPreferences.setMockInitialValues({'job_board_tips_hidden_v1': true});
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.runAsync(() async {
      final file = File('C:/Windows/Fonts/segoeui.ttf');
      if (file.existsSync()) {
        await (FontLoader('CompactTools')
              ..addFont(
                  Future.value(ByteData.sublistView(await file.readAsBytes()))))
            .load();
      }
    });
    Widget app(Widget screen) => MaterialApp(
        theme: ThemeData.dark().copyWith(
            textTheme:
                ThemeData.dark().textTheme.apply(fontFamily: 'CompactTools')),
        builder: (c, child) => MediaQuery(
            data: MediaQuery.of(c).copyWith(
                padding: const EdgeInsets.only(top: 47, bottom: 34),
                viewPadding: const EdgeInsets.only(top: 47, bottom: 34)),
            child: child!),
        home: screen);
    await t.pumpWidget(app(const ReferenceHub()));
    await t.pump();
    expect(t.getBottomRight(find.byKey(const ValueKey('reference-frame'))).dy,
        lessThanOrEqualTo(844 - 34));
    expect(t.takeException(), isNull);
    final capture = GlobalKey();
    await t.pumpWidget(app(
        RepaintBoundary(key: capture, child: const PowerEquationsSolver())));
    await t.pump();
    await t.tap(find.text('AC Lab'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    final viewport =
        t.getRect(find.byKey(const ValueKey('ac-workbench-scroll')));
    final panel = t.getRect(find.byKey(const ValueKey('ac-console-panel')));
    expect(panel.bottom, lessThanOrEqualTo(viewport.bottom + 1));
    expect(t.getRect(find.byKey(const ValueKey('ac-result'))).top,
        greaterThanOrEqualTo(viewport.bottom));
    await t.runAsync(() async {
      final image = await (capture.currentContext!.findRenderObject()!
              as RenderRepaintBoundary)
          .toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory('build/power_preview_qa').createSync(recursive: true);
      File('build/power_preview_qa/ac_compact_iphone.png')
          .writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}

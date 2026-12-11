import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/box_layout_mode.dart';

void main() {
  for (final spec in [
    (const Size(390, 844), 1.0, const EdgeInsets.only(top: 47, bottom: 34)),
    (const Size(320, 568), 1.3, EdgeInsets.zero),
    (const Size(430, 932), 1.5, const EdgeInsets.only(top: 59, bottom: 34))
  ]) {
    testWidgets(
        'Box Layout fits; one tips bar stays seated ${spec.$1} ${spec.$2}',
        (t) async {
      SharedPreferences.setMockInitialValues({});
      t.view.physicalSize = spec.$1;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.runAsync(() async {
        final font = File('C:/Windows/Fonts/segoeui.ttf');
        if (font.existsSync())
          await (FontLoader('BoxFit')
                ..addFont(Future.value(
                    ByteData.sublistView(await font.readAsBytes()))))
              .load();
        await (FontLoader('MaterialIcons')
              ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
            .load();
      });
      await t.pumpWidget(MaterialApp(
          theme: ThemeData.dark().copyWith(
              textTheme:
                  ThemeData.dark().textTheme.apply(fontFamily: 'BoxFit')),
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(spec.$2),
                    padding: spec.$3, viewPadding: spec.$3),
              child: child!),
          home: const RepaintBoundary(
              key: ValueKey('box-fit-capture'), child: BoxLayoutModeScreen())));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byKey(const ValueKey('box-open-layout-file')), findsNothing);
      final tips = find.byKey(const ValueKey('box-pinned-tips'));
      final toggle = find.byKey(const ValueKey('box-main-tips-toggle'));
      expect(toggle.hitTestable(), findsOneWidget);
      expect(
          find.ancestor(of: tips, matching: find.byType(SingleChildScrollView)),
          findsNothing);
      expect(
          find.ancestor(
              of: find.byKey(const ValueKey('box-fit-calculator')),
              matching: find.byType(SingleChildScrollView)),
          findsNothing);
      final bottom = t.getBottomRight(tips).dy;
      final border = find.descendant(of: tips, matching: find.byType(DecoratedBox)).first;
      expect(t.getBottomRight(border).dy,
          lessThanOrEqualTo(spec.$1.height - spec.$3.bottom - 8));
      expect(t.getTopLeft(border).dx, greaterThanOrEqualTo(6));
      expect(t.getBottomRight(border).dx, lessThanOrEqualTo(spec.$1.width - 6));
      expect(find.byKey(const ValueKey('box-main-tips-preview')), findsOneWidget);
      expect(find.text('Start with conduit type or a known box width.'), findsOneWidget);
      await t.tap(toggle);
      await t.pump();
      expect(find.byKey(const ValueKey('box-main-tips-text')), findsOneWidget);
      expect(t.getBottomRight(tips).dy, closeTo(bottom, 1));
      await t.tap(toggle);
      await t.pump();
      if (spec.$1.width == 390)
        await t.runAsync(() async {
          final boundary = t.renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('box-fit-capture')));
          final image = await boundary.toImage();
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          Directory('build/box_fit_qa').createSync(recursive: true);
          File('build/box_fit_qa/main.png')
              .writeAsBytesSync(data!.buffer.asUint8List());
          image.dispose();
        });
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}

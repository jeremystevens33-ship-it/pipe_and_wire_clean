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
    (const Size(430, 1100), 1.5, const EdgeInsets.only(top: 59, bottom: 34))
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
      final tips = find.byKey(const ValueKey('box-layout-legend'));
      final toggle = find.byKey(const ValueKey('box-main-tips-toggle'));
      final frame = find.byKey(const ValueKey('box-calculator-frame'));
      final details = find.byKey(const ValueKey('box-main-tips-text'));
      final panel = find.byKey(const ValueKey('box-main-tips-scroll'));
      expect(find.ancestor(of: toggle, matching: tips), findsOneWidget);
      expect(find.ancestor(of: tips, matching: frame), findsOneWidget);
      expect(find.byKey(const ValueKey('box-pinned-tips')), findsNothing);
      expect(find.descendant(of: tips, matching: find.textContaining('Box width first')),
          findsOneWidget);
      await t.ensureVisible(toggle);
      await t.pump();
      final closedFrame = t.getRect(frame);
      final closedTips = t.getRect(tips);
      final conduitButton = t.getRect(find.text('EMT'));
      if (spec.$1.height == 1100) {
        final preview = find.byKey(const ValueKey('box-layout-preview'));
        expect(closedTips.top - t.getRect(preview).bottom, closeTo(4, 0.1));
      }
      await t.tap(toggle);
      await t.pump();

      expect(find.ancestor(of: details, matching: frame), findsOneWidget);
      expect(find.ancestor(of: details, matching: panel), findsOneWidget);
      expect(t.getBottomLeft(panel).dy, lessThanOrEqualTo(closedTips.top));
      expect(t.getTopLeft(panel).dy, greaterThanOrEqualTo(closedFrame.top));
      expect(t.getRect(find.text('EMT')), conduitButton);
      expect(t.getRect(frame), closedFrame);
      expect(t.getRect(tips), closedTips);
      if (spec.$1.height == 568) {
        final scroll = t.state<ScrollableState>(
            find.descendant(of: panel, matching: find.byType(Scrollable)));
        expect(scroll.position.maxScrollExtent, greaterThan(0));
        await t.drag(panel, const Offset(0, -90));
        await t.pump();
        await t.pump(const Duration(milliseconds: 250));
        expect(scroll.position.pixels, greaterThan(0));
        expect(t.getRect(find.text('EMT')), conduitButton);
        expect(t.getRect(tips), closedTips);
      }

      await t.ensureVisible(toggle);
      await t.tap(toggle);
      await t.pump();
      expect(details, findsNothing);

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

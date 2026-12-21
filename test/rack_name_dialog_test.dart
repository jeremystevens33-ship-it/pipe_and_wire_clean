import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/rack_name_dialog.dart';
import 'package:pipe_and_wire_clean/keypad_6.dart';

void main() {
  for (final size in [const Size(320, 568), const Size(430, 932)]) {
    testWidgets(
        'Rack name starts empty, has a cursor and edits at selection $size',
        (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      String? result;
      await t.runAsync(() async {
        final font = File('C:/Windows/Fonts/segoeui.ttf');
        if (font.existsSync()) {
          await (FontLoader('RackNamePreview')
                ..addFont(Future.value(
                    ByteData.sublistView(await font.readAsBytes()))))
              .load();
        }
        await (FontLoader('MaterialIcons')
              ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
            .load();
      });
      await t.pumpWidget(RepaintBoundary(
          key: const ValueKey('rack-name-capture'),
          child: MaterialApp(
              theme: ThemeData.dark().copyWith(
                  textTheme: ThemeData.dark()
                      .textTheme
                      .apply(fontFamily: 'RackNamePreview')),
              home: Builder(
                  builder: (context) => Scaffold(
                      body: TextButton(
                          onPressed: () async {
                            result = await showRackNameDialog(context);
                          },
                          child: const Text('Name')))))));
      await t.tap(find.text('Name'));
      await t.pumpAndSettle();
      final field =
          t.widget<TextField>(find.byKey(const ValueKey('rack-name-entry')));
      expect(field.controller!.text, '');
      expect(field.showCursor, isTrue);
      expect(field.focusNode!.hasFocus, isTrue);
      final keypad = find.byType(AlphaInputKeypad);
      expect(t.getSize(keypad).width, greaterThan(size.width - 24));
      final keypadBounds = t.getRect(keypad).deflate(2);
      expect(t.getCenter(find.text('M')).dx,
          closeTo(keypadBounds.right - keypadBounds.width / 14, 1));
      if (size.width == 430) {
        await t.runAsync(() async {
          final boundary = t.renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('rack-name-capture')));
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          Directory('build/rack_name_qa').createSync(recursive: true);
          File('build/rack_name_qa/dialog.png')
              .writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      final keys = t.widget<AlphaInputKeypad>(find.byType(AlphaInputKeypad));
      keys.onTap('R');
      keys.onTap('1');
      await t.pump();
      field.controller!.selection = const TextSelection.collapsed(offset: 1);
      keys.onTap('A');
      await t.pump();
      expect(field.controller!.text, 'RA1');
      keys.onTap('⌫');
      await t.pump();
      expect(field.controller!.text, 'R1');
      keys.onTap('✔');
      await t.pumpAndSettle();
      expect(result, 'R1');
      expect(t.takeException(), isNull);
    });
  }
}

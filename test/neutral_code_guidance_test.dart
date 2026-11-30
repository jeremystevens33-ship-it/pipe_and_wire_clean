import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/code_sections/neutral_ccc_code_screen.dart';

void main() {
  for (final size in [const Size(360, 640), const Size(432, 960)]) {
    testWidgets('neutral quick count and sharing guidance fit $size with larger text', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final fontFile = File('C:/Windows/Fonts/arial.ttf');
      if (fontFile.existsSync()) {
        await t.runAsync(() async {
          final loader = FontLoader('Roboto')
            ..addFont(Future.value(ByteData.sublistView(fontFile.readAsBytesSync())));
          await loader.load();
        });
      }
      final preview = GlobalKey();
      await t.pumpWidget(MaterialApp(theme: ThemeData.dark(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!),
        home: RepaintBoundary(key: preview, child: const NeutralCccCodeScreen())));
      await t.pumpAndSettle();
      await t.tap(find.text('Quick count: which neutral adds a CCC?'));
      await t.pumpAndSettle();
      final table = find.byKey(const ValueKey('neutral-ccc-quick-count'));
      await t.ensureVisible(table);
      await t.pumpAndSettle();
      expect(find.text('Wye: TWO phases + neutral, including linear loads'), findsOneWidget);
      expect(find.text('Wye: all THREE phases + neutral; mostly nonlinear loads'), findsOneWidget);
      expect(find.text('Yes'), findsNWidgets(3));
      expect(find.text('No'), findsNWidgets(2));
      expect(t.takeException(), isNull);
      if (size.height > 900) {
        await t.runAsync(() async {
          final boundary = preview.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 1.5);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('.dart_tool/neutral_count_reference.png').writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      final sharing = find.text('When may circuits share one neutral?');
      await t.scrollUntilVisible(sharing, 200);
      await t.ensureVisible(sharing);
      await t.tap(sharing);
      await t.pumpAndSettle();
      expect(find.textContaining('SAME leg or phase'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}

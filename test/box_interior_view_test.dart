import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_interior_view.dart';

void main() {
  for (final profile in [(const Size(360, 640), 1.3), (const Size(432, 960), 1.0)]) {
    testWidgets('open-box diagram fits and reviews live pipe inventory: $profile', (tester) async {
      tester.view.physicalSize = profile.$1;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final boundary = GlobalKey();
      await tester.pumpWidget(MaterialApp(builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(profile.$2)), child: child!),
        home: Scaffold(backgroundColor: const Color(0xFF242424), body: SingleChildScrollView(
          padding: const EdgeInsets.all(16), child: RepaintBoundary(key: boundary,
            child: BoxInteriorView(boxLabel: '5s Deep', fillLabel: '20.25 / 42.00 in³',
              statusColor: Colors.green, deviceCount: 1,
              pipes: [for (var p = 0; p < (profile.$2 == 1.0 ? 4 : 2); p++) BoxInteriorPipe(id: '$p', label: 'Pipe ${p + 1} · 1"',
                wires: const [BoxInteriorWire(label: '12 AWG CU THHN', role: 'H'),
                  BoxInteriorWire(label: '12 AWG CU THHN', role: 'N'),
                  BoxInteriorWire(label: '12 AWG CU THHN', role: 'G')])],
            ))))));
      await tester.pumpAndSettle();
      if (profile.$2 == 1.0) {
        final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final screenshot = await render.toImage(pixelRatio: 1.5);
          final data = await screenshot.toByteData(format: ui.ImageByteFormat.png);
          await File('.dart_tool/box_interior_preview.png').writeAsBytes(data!.buffer.asUint8List());
          screenshot.dispose();
        });
      }
      await tester.ensureVisible(find.text('Pipe inventory'));
      await tester.tap(find.text('Pipe inventory'));
      await tester.pumpAndSettle();
      final summary = find.byKey(const ValueKey('box-view-pipe-summary-1'));
      await tester.ensureVisible(summary);
      await tester.tap(summary);
      await tester.pumpAndSettle();
      expect(find.text('N · 12 AWG CU THHN'), findsOneWidget);
      expect(find.text('G · 12 AWG CU THHN'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}

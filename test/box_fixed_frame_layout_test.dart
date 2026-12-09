import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_interior_view.dart';
import 'package:pipe_and_wire_clean/box_connection_plan.dart';

void main() {
  for (final profile in [
    (const Size(360, 640), 1.3),
    (const Size(432, 960), 1.0)
  ]) {
    testWidgets('box frame stays fixed while contents zoom and pan: $profile',
        (tester) async {
      tester.view.physicalSize = profile.$1;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final plan = BoxConnectionPlan()
        ..circuits = {
          for (var p = 1; p <= 4; p++) 'h$p': {1},
          for (var p = 1; p <= 4; p++) 'n$p': {1},
        }
        ..splices = [
          {'h1', 'h2', 'h3', 'h4'},
          {'n1', 'n2', 'n3', 'n4'}
        ];
      final preview = GlobalKey();
      await tester.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(profile.$2)),
              child: child!),
          home: RepaintBoundary(
              key: preview,
              child: Scaffold(
                  backgroundColor: const Color(0xFF0E0E0E),
                  appBar: AppBar(title: const Text('Box Design')),
                  bottomNavigationBar: const SizedBox(
                      height: 50, child: Center(child: Text('Show tips'))),
                  body: Column(children: [
                    const SizedBox(
                        height: 48,
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [Text('Details'), Text('Box View')])),
                    Expanded(
                        child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: BoxInteriorView(
                                fillAvailableSpace: true,
                                connectionPlan: plan,
                                boxLabel: '5s Deep',
                                fillLabel: '32.50 / 42.00 in³',
                                statusColor: Colors.green,
                                deviceCount: 1,
                                pipes: [
                                  for (var p = 1; p <= 4; p++)
                                    BoxInteriorPipe(
                                        id: 'p$p',
                                        label: 'Pipe $p',
                                        wires: [
                                          BoxInteriorWire(
                                              id: 'h$p',
                                              label: '12 AWG',
                                              role: 'H'),
                                          BoxInteriorWire(
                                              id: 'n$p',
                                              label: '12 AWG',
                                              role: 'N'),
                                          BoxInteriorWire(
                                              id: 'g$p',
                                              label: '12 AWG',
                                              role: 'G'),
                                        ])
                                ]))),
                  ])))));
      await tester.pumpAndSettle();
      Finder key(String name) => find.byKey(ValueKey(name));
      final frame = key('box-fixed-frame');
      expect(tester.getSize(frame).width, profile.$1.width - 8);
      expect(
          tester.getSize(frame).height, greaterThan(profile.$1.height * .22));
      for (final control in [
        'box-wire-zoom-in',
        'box-wire-zoom-out',
      ]) {
        expect(find.ancestor(of: key(control), matching: frame), findsOneWidget);
        expect(tester.getRect(key(control)).bottom,
            lessThanOrEqualTo(tester.getRect(frame).bottom));
      }
      for (final control in [
        'box-circuit-system',
        'box-setup-method',
        'box-setup-pipe'
      ]) {
        expect(tester.getRect(key(control)).bottom,
            greaterThanOrEqualTo(tester.getRect(frame).bottom));
      }
      expect(find.text('Edit connections'), findsNothing);
      await tester.tap(key('box-setup-method'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('By color').last);
      await tester.pumpAndSettle();
      final before = tester.getRect(frame);
      Offset endpoint(String id) => tester.getCenter(key('box-wire-end-$id'));
      final leftEnd = endpoint('h1');
      final rightEnd = endpoint('h2');
      final separation = (endpoint('n1').dy - leftEnd.dy).abs();
      final groundBefore = tester.getRect(key('box-junction-g1|g2|g3|g4'));
      final endSize = tester.getSize(key('box-wire-end-h1'));
      void attached(String id, String pipe, bool left) {
        final drawing = key('box-interior-drawing');
        final dynamic painter = tester.widget<CustomPaint>(drawing).painter;
        final dynamic port =
            (painter.ports as List).firstWhere((dynamic p) => p.end.id == id);
        final from = tester.getTopLeft(drawing) + (port.from as Offset);
        final lip = tester.getRect(key('box-entry-wall-$pipe'));
        expect(from.dx, closeTo(left ? lip.right : lip.left, .01));
        expect(from.dy, inInclusiveRange(lip.top, lip.bottom));
        expect(endpoint(id), tester.getTopLeft(drawing) + (port.tip as Offset));
      }

      attached('h1', 'p1', true);
      attached('h2', 'p2', false);
      final leftWall = tester.getRect(key('box-entry-wall-p1')).left;
      final rightWall = tester.getRect(key('box-entry-wall-p2')).right;
      await tester.tap(key('box-wire-zoom-in'));
      await tester.pumpAndSettle();
      expect((endpoint('n1').dy - endpoint('h1').dy).abs(),
          greaterThan(separation));
      expect(endpoint('h1').dx, closeTo(leftEnd.dx, .01));
      expect(endpoint('h2').dx, closeTo(rightEnd.dx, .01));
      expect(tester.getSize(key('box-wire-end-h1')), endSize);
      expect(tester.getRect(key('box-junction-g1|g2|g3|g4')), groundBefore);
      attached('h1', 'p1', true);
      attached('h2', 'p2', false);
      expect(tester.getRect(frame), before);
      expect(
          tester.getRect(key('box-entry-wall-p1')).left, closeTo(leftWall, .1));
      expect(tester.getRect(key('box-entry-wall-p2')).right,
          closeTo(rightWall, .1));
      final entryY = tester.getCenter(key('box-entry-wall-p1')).dy;
      await tester.dragFrom(before.center, const Offset(-30, 40));
      await tester.pumpAndSettle();
      expect(tester.getRect(frame), before);
      expect(
          tester.getRect(key('box-entry-wall-p1')).left, closeTo(leftWall, .1));
      expect(tester.getRect(key('box-entry-wall-p2')).right,
          closeTo(rightWall, .1));
      expect(endpoint('h1').dx, closeTo(leftEnd.dx, .01));
      expect(endpoint('h2').dx, closeTo(rightEnd.dx, .01));
      expect(tester.getRect(key('box-junction-g1|g2|g3|g4')), groundBefore);
      attached('h1', 'p1', true);
      attached('h2', 'p2', false);
      expect(tester.getCenter(key('box-entry-wall-p1')).dy,
          isNot(closeTo(entryY, .1)));
      await tester.tap(find.text('Fit'));
      await tester.pumpAndSettle();
      await tester.tap(key('box-circuit-system'));
      await tester.pumpAndSettle();
      expect(find.text('277/480V'), findsOneWidget);
      expect(tester.getRect(frame), before);
      expect(tester.takeException(), isNull);
      await tester.tap(key('box-junction-h1|h2|h3|h4'));
      await tester.pumpAndSettle();
      expect(tester.getRect(key('box-splice-details')).top,
          greaterThanOrEqualTo(tester.getRect(frame).bottom));
      expect(tester.takeException(), isNull);
      if (profile.$2 == 1.0) {
        final render = preview.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await render.toImage(pixelRatio: 1.5);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('.dart_tool/box_splice_review_preview.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
    });
  }
}

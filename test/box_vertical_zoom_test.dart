import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_connection_workspace.dart';
import 'package:pipe_and_wire_clean/box_connection_plan.dart';
import 'package:pipe_and_wire_clean/box_interior_models.dart';

void main() {
  testWidgets(
      'uneven four-pipe drawing zooms vertically and restores without detached ends',
      (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final plan = BoxConnectionPlan()
      ..zoom = (Matrix4.identity()
            ..setEntry(0, 0, .7)
            ..setEntry(1, 1, .7)
            ..setEntry(0, 3, -180))
          .storage
          .toList()
      ..circuits = {
        'p1h1': {1},
        'p2h1': {1},
        'p1n1': {1, 3, 5},
        'p2n1': {1, 3, 5}
      }
      ..splices = [
        {'p1h1', 'p2h1'},
        {'p1n1', 'p2n1'}
      ];
    final pipes = [
      for (var p = 1; p <= 4; p++)
        BoxInteriorPipe(id: 'p$p', label: 'Pipe $p', wires: [
          for (var h = 1; h <= (p == 1 ? 6 : 3); h++)
            BoxInteriorWire(id: 'p${p}h$h', role: 'H', label: '12 AWG'),
          for (var n = 1; n <= (p == 1 ? 3 : 1); n++)
            BoxInteriorWire(id: 'p${p}n$n', role: 'N', label: '12 AWG'),
          BoxInteriorWire(id: 'g$p', role: 'G', label: '12 AWG'),
        ])
    ];
    final preview = GlobalKey();
    Future<void> mount() async {
      await tester.pumpWidget(MaterialApp(
          home: RepaintBoundary(
              key: preview,
              child: Scaffold(
                  body: SafeArea(
                      child: BoxConnectionWorkspace(
                          plan: plan,
                          pipes: pipes,
                          deviceCount: 0,
                          fillAvailableSpace: true,
                          statusColor: Colors.green,
                          onPipeTap: (_) {}))))));
      await tester.pumpAndSettle();
    }

    await mount();
    Finder key(String k) => find.byKey(ValueKey(k));
    dynamic drawing() =>
        tester.widget<CustomPaint>(key('box-interior-drawing')).painter;
    Offset endpoint(String id) => tester.getCenter(key('box-wire-end-$id'));
    final xs = {
      for (final dynamic p in drawing().ports)
        p.end.id as String: (p.tip as Offset).dx
    };
    final ground = tester.getRect(key('box-junction-g1|g2|g3|g4'));
    final size = tester.getSize(key('box-wire-end-p1h1'));
    void check() {
      final origin = tester.getTopLeft(key('box-interior-drawing'));
      for (final dynamic p in drawing().ports) {
        expect((p.tip as Offset).dx, closeTo(xs[p.end.id]!, .001));
        final wall = key('box-entry-wall-${p.end.pipe.id}');
        if (wall.evaluate().isEmpty) continue;
        final rect = tester.getRect(wall);
        final from = origin + (p.from as Offset);
        expect(from.dx,
            closeTo(p.end.pipeIndex.isEven ? rect.right : rect.left, .001));
        expect(from.dy, inInclusiveRange(rect.top, rect.bottom));
      }
      expect(tester.getRect(key('box-junction-g1|g2|g3|g4')), ground);
      expect(tester.getSize(key('box-wire-end-p1h1')), size);
      expect((drawing().junctions as List).map((dynamic j) => j.label),
          containsAll(['1', '1/3/5', 'G']));
    }

    check();
    for (var p = 1; p <= 4; p++) {
      final label = tester.widget<Text>(key('box-entry-label-p$p'));
      expect(label.data, 'P\n$p');
      expect(label.style!.color, Colors.white);
      final connector = tester.widget<Container>(key('box-entry-wall-p$p'));
      final decoration = connector.decoration! as BoxDecoration;
      expect(decoration.gradient, isNull);
      expect(decoration.image, isNull);
      expect(tester.getSize(key('box-entry-wall-p$p')), const Size(20, 44));
    }
    final gap = (endpoint('p1h1').dy - endpoint('p1h2').dy).abs();
    final frame = tester.getRect(key('box-fixed-frame'));
    final a = await tester.createGesture(pointer: 1);
    final b = await tester.createGesture(pointer: 2);
    await a.down(frame.center + const Offset(-35, -45));
    await b.down(frame.center + const Offset(35, 45));
    await tester.pump();
    await a.moveTo(frame.center + const Offset(-70, -95));
    await b.moveTo(frame.center + const Offset(70, 95));
    await tester.pump();
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect((endpoint('p1h1').dy - endpoint('p1h2').dy).abs(), greaterThan(gap));
    check();
    await tester.dragFrom(frame.center, const Offset(70, -100));
    await tester.pumpAndSettle();
    check();
    await tester.sendEventToBinding(PointerScrollEvent(
        position: frame.center, scrollDelta: const Offset(80, 60)));
    await tester.pumpAndSettle();
    check();
    final positions = {
      for (final dynamic p in drawing().ports)
        p.end.id as String: p.tip as Offset
    };
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await mount();
    check();
    for (final dynamic p in drawing().ports) {
      expect(p.tip, positions[p.end.id]);
    }
    expect(plan.zoom![0], 1);
    expect(plan.zoom![12], 0);
    await tester.tap(find.text('Fit'));
    await tester.pumpAndSettle();
    check();
    final render =
        preview.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await render.toImage(pixelRatio: 1.5);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('.dart_tool/box_vertical_zoom.png')
          .writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
    });
    final groundPositions = {
      for (final dynamic p in drawing().ports)
        p.end.id as String: p.tip as Offset
    };
    await tester.tap(key('box-junction-g1|g2|g3|g4'));
    await tester.pumpAndSettle();
    expect(tester.getRect(key('box-splice-details')).top,
        greaterThanOrEqualTo(tester.getRect(key('box-fixed-frame')).bottom));
    for (final dynamic p in drawing().ports) {
      expect((p.tip as Offset).dx, groundPositions[p.end.id]!.dx);
    }
    final beforeReviewScroll = (drawing().ports.first.tip as Offset).dy;
    await tester.dragFrom(
        tester.getRect(key('box-fixed-frame')).center, const Offset(0, -60));
    await tester.pumpAndSettle();
    expect((drawing().ports.first.tip as Offset).dy, isNot(beforeReviewScroll));
    expect(key('box-splice-details'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    for (final id in ['p1h1', 'p2h1', 'p3h1']) {
      await tester.tap(key('box-wire-end-$id'));
      await tester.pumpAndSettle();
    }
    await tester.tap(key('box-more-actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pass through').last);
    await tester.pumpAndSettle();
    await tester.tap(key('box-connect-through'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Deselect the extra ends.'), findsOneWidget);
    expect(plan.splices.first, {'p1h1', 'p2h1'});
    expect(tester.takeException(), isNull);
  });
}

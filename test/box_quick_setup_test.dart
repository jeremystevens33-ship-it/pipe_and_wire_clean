import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_connection_workspace.dart';
import 'package:pipe_and_wire_clean/box_connection_plan.dart';
import 'package:pipe_and_wire_clean/box_interior_models.dart';
import 'package:pipe_and_wire_clean/circuit_phase_colors.dart';

void main() {
  testWidgets(
      'low voltage swatches offer black red blue with one-tap selection',
      (tester) async {
    final plan = BoxConnectionPlan()..colors = {'h1': 0xFF795548};
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: BoxConnectionWorkspace(
                    plan: plan,
                    deviceCount: 0,
                    statusColor: Colors.green,
                    onPipeTap: (_) {},
                    pipes: const [
          BoxInteriorPipe(
              id: 'p1',
              label: 'Pipe 1',
              wires: [BoxInteriorWire(id: 'h1', role: 'H', label: '12 AWG')])
        ])))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('box-view-pipe-p1')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Black'), findsOneWidget);
    expect(find.byTooltip('Red'), findsOneWidget);
    expect(find.byTooltip('Blue'), findsOneWidget);
    expect(find.byTooltip('Brown'), findsNothing);
    expect(find.byTooltip('Orange'), findsNothing);
    await tester.tap(find.byTooltip('Blue'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('box-pipe-setup-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('box-connections-done')));
    await tester.pumpAndSettle();
    expect(plan.colors['h1'], 0xFF2196F3);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'four pipes keep same-number circuits on different panels distinct',
      (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final plan = BoxConnectionPlan()..system = CircuitColorSystem.highVoltage;
    final pipes = [
      for (var p = 1; p <= 4; p++)
        BoxInteriorPipe(id: 'p$p', label: 'Pipe $p', wires: [
          BoxInteriorWire(
              id: 'h$p', role: 'H', label: '12 AWG', matchKey: '12H'),
          BoxInteriorWire(
              id: 'n$p', role: 'N', label: '12 AWG', matchKey: '12N'),
          BoxInteriorWire(
              id: 'extra$p', role: 'H', label: '12 AWG', matchKey: '12H'),
          BoxInteriorWire(
              id: 'g$p', role: 'G', label: '12 AWG', matchKey: '12G'),
        ])
    ];
    for (var p = 1; p <= 4; p++) {
      for (final role in ['h', 'n']) {
        plan.circuits['$role$p'] = {1};
        plan.panels['$role$p'] = p.isOdd ? 'LP-1' : 'LP-2';
      }
    }
    plan.splices = [
      {'h1', 'h3'},
      {'n1', 'n3'},
      {'h2', 'h4'},
      {'n2', 'n4'}
    ];
    final preview = GlobalKey();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: RepaintBoundary(
                    key: preview,
                    child: BoxConnectionWorkspace(
                        pipes: pipes,
                        deviceCount: 1,
                        statusColor: Colors.green,
                        plan: plan,
                        onPipeTap: (_) {}))))));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('box-junction-h1|h3')), findsOneWidget);
    expect(find.byKey(const ValueKey('box-junction-h2|h4')), findsOneWidget);
    final render =
        preview.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await render.toImage(pixelRatio: 1.5);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('.dart_tool/box_quick_four_pipe_preview.png')
          .writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
    });
    await tester.tap(find.byKey(const ValueKey('box-junction-h1|h3')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Panel LP-1'), findsNWidgets(2));
    expect(find.textContaining('Panel LP-2'), findsNothing);
    final dynamic painter = tester
        .widget<CustomPaint>(find.byKey(const ValueKey('box-interior-drawing')))
        .painter;
    expect(painter.focused, 'h1|h3');
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    final frame = tester.getRect(find.byKey(const ValueKey('box-fixed-frame')));
    expect(
        frame.contains(
            tester.getCenter(find.byKey(const ValueKey('box-wire-end-h1')))),
        isTrue);
    expect(
        frame.contains(
            tester.getCenter(find.byKey(const ValueKey('box-wire-end-h3')))),
        isTrue);
    await tester.runAsync(() async {
      final image = await render.toImage(pixelRatio: 1.5);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('.dart_tool/box_focus_preview.png')
          .writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
    });
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'pipe color setup, inheritance, ground corner and later circuit details',
      (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final plan = BoxConnectionPlan()..system = CircuitColorSystem.highVoltage;
    final pipes = [
      for (var p = 1; p <= 2; p++)
        BoxInteriorPipe(id: 'p$p', label: 'Pipe $p', wires: [
          BoxInteriorWire(
              id: 'h$p', role: 'H', label: '12 AWG', matchKey: '12H'),
          BoxInteriorWire(
              id: 'n$p', role: 'N', label: '12 AWG', matchKey: '12N'),
          BoxInteriorWire(
              id: 'g$p', role: 'G', label: '12 AWG', matchKey: '12G'),
        ])
    ];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: BoxConnectionWorkspace(
                    pipes: pipes,
                    deviceCount: 0,
                    statusColor: Colors.green,
                    plan: plan,
                    onPipeTap: (_) {})))));
    await tester.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    Finder key(String key) => find.byKey(ValueKey(key));
    expect(find.text('Edit connections'), findsNothing);
    expect(
        find.text(
            'Set up a pipe below, or tap two matching wire ends to splice.'),
        findsOneWidget);
    await tap(key('box-setup-method'));
    await tap(find.text('By color').last);
    expect(find.textContaining('Choose a pipe below'), findsOneWidget);
    await tap(key('box-setup-pipe'));
    await tap(find.text('Pipe 1').last);
    expect(find.textContaining('Tap Set up to edit'), findsOneWidget);
    await tap(key('box-setup-open'));
    await tap(find.byTooltip('Brown'));
    await tap(key('box-pipe-setup-save'));
    expect(plan.colors, isEmpty);
    expect(find.textContaining('Tap a configured wire'), findsOneWidget);
    expect(tester.widget<InkWell>(key('box-splice')).onTap, isNull);
    await tap(key('box-wire-end-h1'));
    expect(find.text('Tap the matching wire in another pipe'), findsOneWidget);
    await tap(key('box-wire-end-h2'));
    expect(key('box-splice'), findsOneWidget);
    expect(key('box-connect-through'), findsNothing);
    await tap(key('box-splice'));
    await tap(key('box-connections-done'));
    expect(plan.colors, {'h1': 0xFF795548, 'h2': 0xFF795548});
    expect(plan.splices.single, {'h1', 'h2'});
    expect(plan.circuits, {'h2': <int>{}});
    expect(key('box-junction-g1|g2'), findsOneWidget);
    await tap(key('box-junction-h1|h2'));
    expect(tester.getRect(key('box-splice-details')).top,
        greaterThanOrEqualTo(tester.getRect(key('box-fixed-frame')).bottom));
    await tap(find.text('Circuit / panel'));
    tester.widget<TextFormField>(find.byType(TextFormField)).controller!.text =
        'LP-1';
    await tester.pump();
    await tap(key('box-circuit-assign-save'));
    await tap(key('box-connections-done'));
    expect(plan.panels['h1'], 'LP-1');
    expect(plan.panels['h2'], 'LP-1');
    expect(plan.circuits['h1'], {1});
    expect(plan.splices.single, {'h1', 'h2'});
    final dynamic drawing =
        tester.widget<CustomPaint>(key('box-interior-drawing')).painter;
    expect(
        (drawing.junctions as List)
            .firstWhere((dynamic n) => n.id == 'h1|h2')
            .label,
        '1');
    await tap(find.text('Fit'));
    await tap(key('box-junction-g1|g2'));
    await tap(find.text('Ground bar'));
    await tap(key('box-connections-done'));
    expect(plan.groundBar, isTrue);
    expect(key('box-junction-g1|g2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'pipe circuit setup explicitly pairs neutral and separates panel identities',
      (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final plan = BoxConnectionPlan()
      ..panels = {'h2': 'OTHER'}
      ..circuits = {
        'h2': {1}
      };
    final pipes = [
      for (var p = 1; p <= 2; p++)
        BoxInteriorPipe(id: 'p$p', label: 'Pipe $p', wires: [
          BoxInteriorWire(
              id: 'h$p', role: 'H', label: '12 AWG', matchKey: '12H'),
          BoxInteriorWire(
              id: 'n$p', role: 'N', label: '12 AWG', matchKey: '12N'),
        ])
    ];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: BoxConnectionWorkspace(
                    pipes: pipes,
                    deviceCount: 0,
                    statusColor: Colors.green,
                    plan: plan,
                    onPipeTap: (_) {})))));
    await tester.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    Finder key(String key) => find.byKey(ValueKey(key));
    await tap(key('box-setup-method'));
    await tap(find.text('By circuit').last);
    await tap(key('box-view-pipe-p1'));
    tester.widget<TextFormField>(find.byType(TextFormField)).controller!.text =
        'LP-1';
    await tester.pump();
    await tap(key('box-pipe-circuit-h1'));
    await tap(find.text('Circuit 1').last);
    await tap(key('box-pipe-neutral-h1'));
    await tap(find.text('P1-N1').last);
    await tap(key('box-pipe-setup-save'));
    await tap(key('box-wire-end-h1'));
    await tap(key('box-wire-end-h2'));
    expect(find.textContaining('Different panel or connected circuit'),
        findsOneWidget);
    await tap(key('box-connections-done'));
    expect(plan.circuits['h1'], {1});
    expect(plan.circuits['n1'], {1});
    expect(plan.circuits['n2'], isNull);
    expect(plan.panels['h2'], 'OTHER');
    expect(plan.splices, isEmpty);
    expect(tester.takeException(), isNull);
  });
}

import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_connection_plan.dart';
import 'package:pipe_and_wire_clean/box_connection_workspace.dart';
import 'package:pipe_and_wire_clean/box_conductor_uses.dart';
import 'package:pipe_and_wire_clean/box_device.dart';
import 'package:pipe_and_wire_clean/box_interior_models.dart';

void main() {
  testWidgets(
      'same-side neutral splice has separate inlets and pass-throughs stay outside',
      (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final plan = BoxConnectionPlan()
      ..splices = [
        {'h1', 'out1'},
        {'n2', 'n3'}
      ]
      ..deviceKinds = {0: BoxDeviceKind.receptacle}
      ..deviceLinks = [const BoxDeviceLink(0, 'n2', pigtail: true)];
    final preview = GlobalKey();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: RepaintBoundary(
                key: preview,
                child: BoxConnectionWorkspace(
                    plan: plan,
                    deviceCount: 1,
                    fillAvailableSpace: true,
                    statusColor: Colors.green,
                    onPipeTap: (_) {},
                    pipes: const [
                      BoxInteriorPipe(id: 'p1', label: 'Pipe 1', wires: [
                        BoxInteriorWire(id: 'h1', role: 'H', label: '12 AWG'),
                        BoxInteriorWire(
                            id: 'same1',
                            role: 'H',
                            label: '12 AWG',
                            matchKey: '12H',
                            use: BoxConductorUse.pullThrough,
                            partnerId: 'same3'),
                        BoxInteriorWire(
                            id: 'cross1',
                            role: 'H',
                            label: '12 AWG',
                            matchKey: '12H',
                            use: BoxConductorUse.pullThrough,
                            partnerId: 'cross2'),
                        BoxInteriorWire(id: 'n2', role: 'N', label: '12 AWG')
                      ]),
                      BoxInteriorPipe(id: 'p2', label: 'Pipe 2', wires: [
                        BoxInteriorWire(id: 'out1', role: 'H', label: '12 AWG'),
                        BoxInteriorWire(
                            id: 'cross2',
                            role: 'H',
                            label: '12 AWG',
                            matchKey: '12H',
                            use: BoxConductorUse.pullThrough,
                            partnerId: 'cross1')
                      ]),
                      BoxInteriorPipe(id: 'p3', label: 'Pipe 3', wires: [
                        BoxInteriorWire(
                            id: 'same3',
                            role: 'H',
                            label: '12 AWG',
                            matchKey: '12H',
                            use: BoxConductorUse.pullThrough,
                            partnerId: 'same1'),
                        BoxInteriorWire(id: 'n3', role: 'N', label: '12 AWG')
                      ]),
                    ])))));
    await tester.pumpAndSettle();
    final canvas = find.byKey(const ValueKey('box-interior-drawing'));
    final dynamic drawing = tester.widget<CustomPaint>(canvas).painter;
    final dynamic node =
        drawing.junctions.firstWhere((dynamic n) => n.id == 'n2|n3');
    final point = node.point as Offset;
    expect(drawing.wireAt(point + const Offset(-23, -8)), 'n2');
    expect(drawing.wireAt(point + const Offset(-23, 8)), 'n3');
    // The pigtail leaves midway between those inlets, from the same node.
    expect(drawing.wireAt(point + const Offset(-23, 0)), 'n2');
    dynamic port(String id) =>
        drawing.ports.firstWhere((dynamic p) => p.end.id == id);
    expect(
        drawing.wireAt(Offset(
            70,
            ((port('same1').tip as Offset).dy +
                    (port('same3').tip as Offset).dy) /
                2)),
        'same1');
    final size = tester.getSize(canvas);
    expect(drawing.wireAt(Offset(size.width / 2, size.height - 36)), 'cross1');
    final device = tester.getRect(find.byKey(const ValueKey('box-device-0')));
    final origin = tester.getTopLeft(canvas);
    expect(device.bottom - origin.dy, lessThan(size.height - 36));
    expect(plan.splices, [
      {'h1', 'out1'},
      {'n2', 'n3'}
    ]);
    expect(plan.deviceLinks.single.pigtail, isTrue);
    await tester.runAsync(() async {
      final image = await (preview.currentContext!.findRenderObject()!
              as RenderRepaintBoundary)
          .toImage(pixelRatio: 1.5);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('.dart_tool/box_perimeter_routes.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
    expect(tester.takeException(), isNull);
  });
}

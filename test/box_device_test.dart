import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:pipe_and_wire_clean/box_device.dart';
import 'package:pipe_and_wire_clean/box_connection_plan.dart';
import 'package:pipe_and_wire_clean/box_conductor_uses.dart';
import 'package:pipe_and_wire_clean/box_interior_view.dart';

const pipes = [
  BoxInteriorPipe(id: 'p1', label: 'Pipe 1', wires: [
    BoxInteriorWire(id: 'h1', role: 'H', label: '12 AWG'),
    BoxInteriorWire(id: 'n1', role: 'N', label: '12 AWG'),
  ]),
  BoxInteriorPipe(id: 'p2', label: 'Pipe 2', wires: [
    BoxInteriorWire(id: 'n2', role: 'N', label: '12 AWG'),
  ]),
];

void main() {
  test('switch leg colors survive saving and older links remain feeds', () {
    for (final leg in [1, 2]) {
      final link = BoxDeviceLink.fromJson(
          BoxDeviceLink(0, 'h1', switchLeg: leg).toJson());
      expect(link.switchLeg, leg);
      expect(link.switchLegColor,
          leg == 1 ? const Color(0xFFFF80AB) : const Color(0xFFB388FF));
    }
    expect(BoxDeviceLink.fromJson(
        {'device': 0, 'wire': 'h1', 'pigtail': false}).switchLegColor, isNull);
  });

  testWidgets('switch connection chooser saves pink and purple outgoing legs',
      (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final plan = BoxConnectionPlan()
      ..deviceKinds = {0: BoxDeviceKind.switchDevice};
    await tester.pumpWidget(MaterialApp(theme: ThemeData.dark(),
        home: Scaffold(body: BoxInteriorView(
            connectionPlan: plan, pipes: pipes, deviceCount: 1,
            fillAvailableSpace: true, boxLabel: '5s Deep',
            fillLabel: '0%', statusColor: Colors.green))));
    await tester.pumpAndSettle();
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }
    Finder key(String value) => find.byKey(ValueKey(value));
    for (final leg in [1, 2, 0]) {
      await tap(key('box-wire-end-h1'));
      await tap(key('box-more-actions'));
      await tap(find.text('Connect to device').last);
      await tap(key('box-device-switch-leg'));
      await tap(find.text(BoxDeviceLink(0, '', switchLeg: leg)
          .switchLegLabel).last);
      await tap(key('box-device-connect-confirm'));
      await tap(key('box-connections-done'));
      expect(plan.deviceLinks.single.switchLeg, leg);
      expect(plan.deviceLinks.single.pigtail, isFalse);
      expect(key('box-junction-h1'), findsNothing);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'direct wire and splice pigtail connect to optional large device symbols and undo',
      (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final plan = BoxConnectionPlan()
      ..splices = [
        {'n1', 'n2'}
      ];
    BoxConnectionDraft? saved;
    var count = 1;
    late StateSetter change;
    final preview = GlobalKey();
    Future<void> mount() async {
      await tester.pumpWidget(MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(body: StatefulBuilder(builder: (context, update) {
            change = update;
            return RepaintBoundary(
                key: preview,
                child: BoxInteriorView(
                    connectionPlan: plan,
                    fillAvailableSpace: true,
                    pipes: pipes,
                    deviceCount: count,
                    boxLabel: '5s Deep',
                    fillLabel: '6.75 / 42.00 in³',
                    statusColor: Colors.green,
                    onSaveConnections: (d) => saved = d));
          }))));
      await tester.pumpAndSettle();
    }

    Finder key(String k) => find.byKey(ValueKey(k));
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    Future<void> option(String text) async {
      await tap(key('box-more-actions'));
      expect(tester.widgetList<PopupMenuItem<String>>(
          find.byType(PopupMenuItem<String>)).map((item) => item.value).toList(),
          ['splice', 'through', 'device', 'color', 'disconnect', 'assign']);
      await tap(find.text(text).last);
    }

    await mount();
    Future<void> capture(String name) async {
      await tester.runAsync(() async {
        final boundary = preview.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1.5);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('.dart_tool/$name.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    await capture('box_device_light');
    expect(tester.getSize(key('box-device-0')).height, 88);
    expect(tester.getSize(key('box-device-0')).width, greaterThan(50));
    expect(tester.widget<BoxDeviceSymbol>(key('box-device-0')).kind,
        BoxDeviceKind.light);
    await tap(key('box-device-toggle'));
    expect(key('box-device-0'), findsNothing);
    expect(plan.workingDraft,
        isNull); // Visibility works before any setup/editing.
    await tap(key('box-device-toggle'));
    expect(key('box-device-0'), findsOneWidget);
    Future<void> direct() async {
      await tap(key('box-wire-end-h1'));
      await option('Connect to device');
      await tap(key('box-device-kind'));
      await tap(find.text('Receptacle').last);
      await tap(key('box-device-connect-confirm'));
    }

    await direct();
    expect(plan.deviceLinks, isEmpty);
    await tap(key('box-undo'));
    final dynamic drawing =
        tester.widget<CustomPaint>(key('box-interior-drawing')).painter;
    expect(drawing.draft.deviceLinks, isEmpty);
    await direct();
    await tap(key('box-connections-done'));
    expect(plan.deviceLinks.single.wireId, 'h1');
    expect(plan.deviceLinks.single.pigtail, isFalse);
    expect(key('box-junction-h1'), findsNothing);
    final dynamic directDrawing =
        tester.widget<CustomPaint>(key('box-interior-drawing')).painter;
    expect(directDrawing.junctions.any((dynamic n) => n.id == 'h1'), isFalse);
    await tap(key('box-junction-n1|n2'));
    await tap(key('box-splice-connect-device'));
    await tap(key('box-device-kind'));
    await tap(find.text('Switch').last);
    await tap(key('box-device-connect-confirm'));
    await tap(key('box-connections-done'));
    expect(plan.deviceLinks.length, 2);
    expect(plan.deviceLinks.last.pigtail, isTrue);
    expect(key('box-junction-n1|n2'), findsOneWidget);
    await capture('box_device_connected');
    expect(plan.deviceKinds[0], BoxDeviceKind.switchDevice);
    await tap(key('box-device-0'));
    await tap(find.byKey(const ValueKey('box-device-edit-kind')));
    await tap(find.text('Receptacle').last);
    await tap(key('box-device-edit-save'));
    await tap(key('box-connections-done'));
    await capture('box_device_side_terminals');
    expect(plan.splices.single, {'n1', 'n2'});
    expect(
        boxConductorVolume([
          for (final e in saved!.uses.entries)
            BoxConductorEntry(
                id: e.key,
                pipeId: e.key == 'n2' ? 'p2' : 'p1',
                label: e.key,
                matchKey: '12',
                volume: 2.25,
                use: e.value.use,
                partnerId: e.value.partnerId)
        ]),
        6.75);
    await tap(key('box-device-toggle'));
    expect(key('box-device-0'), findsNothing);
    await tap(key('box-connections-done'));
    expect(plan.showDevices, isFalse);
    expect(plan.deviceLinks.length, 2);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await mount();
    expect(key('box-device-0'), findsNothing);
    await tap(key('box-device-toggle'));
    expect(key('box-device-0'), findsOneWidget);
    await tap(key('box-device-0'));
    await tap(find.byTooltip('Disconnect from device').first);
    await tap(key('box-device-edit-save'));
    await tap(key('box-connections-done'));
    expect(plan.deviceLinks.length, 1);
    expect(plan.splices.single, {'n1', 'n2'});
    await tap(key(
        'box-wire-end-h1')); // Enter editing so device-count cleanup can be saved.
    change(() => count = 0);
    await tester.pumpAndSettle();
    expect(key('box-device-0'), findsNothing);
    await tap(key('box-more-actions'));
    expect(find.text('Connect to device'), findsNothing);
    await tap(find.text('Splice').last);
    await tap(key('box-connections-done'));
    expect(plan.deviceLinks, isEmpty);
    expect(plan.deviceKinds, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('large pull boxes do not show the device workflow',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: BoxInteriorView(
                pipes: pipes,
                deviceCount: 1,
                boxLabel: '6x6x4',
                fillLabel: '6.75 / 144 in³',
                statusColor: Colors.green))));
    await tester.pumpAndSettle();
    expect(find.byType(BoxDeviceSymbol), findsNothing);
    await tester.tap(find.byKey(const ValueKey('box-wire-end-h1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('box-more-actions')));
    await tester.pumpAndSettle();
    expect(find.text('Connect to device'), findsNothing);
    expect(find.text('Hide device'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test(
      'device geometry keeps four symbols inside a narrow box and pages to remaining devices',
      () {
    final first = boxDevicePositions(6, const Size(354, 600));
    expect(first.length, 4);
    expect(first.first.rect.left, greaterThan(20));
    expect(first.last.rect.right, lessThan(310));
    expect(
        boxDevicePositions(6, const Size(354, 600), page: 1)
            .map((d) => d.index),
        [4, 5]);
  });
}

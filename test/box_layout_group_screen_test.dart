import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/box_layout_mode.dart';
import 'package:pipe_and_wire_clean/box_layout_file.dart';
import 'package:pipe_and_wire_clean/pw_file_button.dart';
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'box_layout_strut_test.dart' show enterBoxInches;

Future<List<MethodCall>> openDrawing(
  WidgetTester t, {
  List<String> sizes = const ['1', '2', '1'],
  List<double> marks = const [4, 8, 12],
  Size screen = const Size(430, 932),
  double textScale = 1,
}) async {
  final shared = <MethodCall>[];
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = screen;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.runAsync(() async {
    // Optional font for local screenshots; tests also run on Mac/Linux.
    final previewFont = File('C:/Windows/Fonts/segoeui.ttf');
    if (await previewFont.exists()) {
      await (FontLoader('BoxGroupPreview')
            ..addFont(Future.value(
                ByteData.sublistView(await previewFont.readAsBytes()))))
          .load();
    }
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('pipe_and_wire/box_view'), (_) async => null);
  addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('pipe_and_wire/box_view'), null));
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('pipe_and_wire/share'), (call) async {
    shared.add(call);
    return null;
  });
  addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('pipe_and_wire/share'), null));
  await t.pumpWidget(RepaintBoundary(
      key: const ValueKey('group-capture'),
      child: MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!),
          theme: ThemeData.dark().copyWith(
              textTheme: ThemeData.dark()
                  .textTheme
                  .apply(fontFamily: 'BoxGroupPreview')),
          home: BoxLayoutModeScreen(prePopulatedConduits: [
            for (final size in sizes)
              ConduitData(size: size, conduitType: BoxLayoutConduitType.emt),
          ], preCalculatedCenterMarks: marks, prePopulatedStrutDepth: 1.625))));
  await t.pump();
  for (final label in ['2', '4', '✓']) {
    await t.ensureVisible(find.text(label).first);
    await t.tap(find.text(label).first);
    await t.pump();
  }
  await tapControl(t, 'box-expand-layout');
  return shared;
}

Future<void> tapControl(WidgetTester t, String key) async {
  await t.ensureVisible(find.byKey(ValueKey(key)));
  await t.tap(find.byKey(ValueKey(key)));
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

dynamic painter(WidgetTester t) => t
    .widget<CustomPaint>(find
        .descendant(
            of: find.byKey(const ValueKey('box-expanded-drawing')),
            matching: find.byType(CustomPaint))
        .first)
    .painter;
RenderBox drawing(WidgetTester t) => t.renderObject<RenderBox>(
    find.byKey(const ValueKey('box-expanded-drawing')));

void main() {
  testWidgets(
      'expanded width recenters manual positions and Undo restores them',
      (t) async {
    final shared = await openDrawing(t);
    final start = painter(t).g.center(0) as Offset;
    final pixels = painter(t).g.scale as double;
    final drag = await t.startGesture(drawing(t).localToGlobal(start));
    await t.pump(const Duration(milliseconds: 600));
    await drag.moveTo(drawing(t).localToGlobal(start + Offset(pixels, 0)));
    await t.pump();
    await drag.up();
    await t.pump(const Duration(milliseconds: 400));
    expect(painter(t).rows[0].row.customCenters, isTrue);
    final before = List<double>.from(painter(t).rows[0].centers);
    final ods = List<double>.from(painter(t).rows[0].ods);
    await tapControl(t, 'box-expanded-width');
    await enterBoxInches(t, 36);
    final after = List<double>.from(painter(t).rows[0].centers);
    expect(painter(t).g.width, 36);
    expect((after.first - ods.first / 2) + (after.last + ods.last / 2),
        closeTo(36, 1e-9));
    for (var i = 1; i < after.length; i++) {
      expect(after[i] - after[0], closeTo(before[i] - before[0], 1e-9));
    }
    t
        .widget<PwFileButton>(find.byKey(const ValueKey('box-expanded-print')))
        .onSelected(PwFileAction.share);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    final exported = BoxLayoutFile.decode((shared
        .singleWhere((call) => call.method == 'shareFile')
        .arguments as Map)['text'] as String);
    expect(exported.layout['rows'][0][7], after);
    await tapControl(t, 'box-expanded-width');
    await enterBoxInches(t, 12);
    final narrower = List<double>.from(painter(t).rows[0].centers);
    expect((narrower.first - ods.first / 2) + (narrower.last + ods.last / 2),
        closeTo(12, 1e-9));
    expect(narrower.last - narrower.first,
        closeTo(before.last - before.first, 1e-9));
    await tapControl(t, 'box-expanded-undo');
    expect(painter(t).g.width, 36);
    expect(painter(t).rows[0].centers, after);
    await tapControl(t, 'box-expanded-undo');
    expect(painter(t).g.width, 24);
    expect(painter(t).rows[0].centers, before);
    expect(t.takeException(), isNull);
    await tapControl(t, 'box-expanded-close');
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
      'select a group, cross another pipe, preserve spacing and Undo together',
      (t) async {
    final shared = await openDrawing(t);
    final before = List<double>.from(painter(t).rows[0].centers);
    final sizes = List<String>.from(painter(t).rows[0].row.pipes);
    await t.longPressAt(
        drawing(t).localToGlobal(painter(t).g.center(0) as Offset));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(Checkbox), findsNWidgets(3));
    await tapControl(t, 'box-select-pipe-1');
    expect(find.textContaining('2 selected'), findsOneWidget);
    final start = painter(t).g.center(0) as Offset;
    final pixels = painter(t).g.scale as double;
    final gesture = await t.startGesture(drawing(t).localToGlobal(start));
    await t.pump(const Duration(milliseconds: 20));
    await gesture.moveTo(drawing(t).localToGlobal(start + const Offset(6, 0)));
    await t.pump();
    // A small movement must begin dragging without the usual pan hesitation.
    expect(painter(t).rows[0].centers[0], greaterThan(before[0]));
    await gesture
        .moveTo(drawing(t).localToGlobal(start + Offset(10 * pixels, 0)));
    await t.pump();
    await gesture.up();
    await t.pump(const Duration(milliseconds: 400));
    final moved = List<double>.from(painter(t).rows[0].centers);
    expect(moved[0], closeTo(before[2], 1e-6));
    expect(moved[2] - moved[1], closeTo(before[1] - before[0], 1e-6));
    expect(painter(t).rows[0].row.pipes, [sizes[2], sizes[0], sizes[1]]);
    expect(painter(t).groupSelected, {1, 2});
    t
        .widget<PwFileButton>(find.byKey(const ValueKey('box-expanded-print')))
        .onSelected(PwFileAction.share);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    final exported = BoxLayoutFile.decode((shared
        .singleWhere((call) => call.method == 'shareFile')
        .arguments as Map)['text'] as String);
    expect(exported.layout['rows'][0][7], moved);
    expect(exported.layout['rows'][0][1], [sizes[2], sizes[0], sizes[1]]);
    await t.runAsync(() async {
      final boundary = t.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('group-capture')));
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory('build/box_group_qa').createSync(recursive: true);
      File('build/box_group_qa/group.png')
          .writeAsBytesSync(data!.buffer.asUint8List());
      image.dispose();
    });
    await tapControl(t, 'box-expanded-undo');
    expect(painter(t).rows[0].centers, before);
    expect(painter(t).rows[0].row.pipes, sizes);
    expect(find.byType(Checkbox), findsNothing);
    await tapControl(t, 'box-expanded-select');
    expect(find.byType(Checkbox), findsNWidgets(3));
    await tapControl(t, 'box-group-selection-close');
    expect(find.byType(Checkbox), findsNothing);
    expect(find.byKey(const ValueKey('box-expanded-drawing')), findsOneWidget);
    expect(painter(t).rows[0].centers, before);
    expect(t.takeException(), isNull);
    await tapControl(t, 'box-expanded-close');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'centerline shows true box midpoint and toggles without changing geometry',
      (t) async {
    await openDrawing(t);
    final before = List<double>.from(painter(t).rows[0].centers);
    expect(painter(t).showCenterline, isTrue);
    expect(painter(t).centerlineMidpoint, 12);

    final controller = t
        .widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .transformationController!;
    controller.value = Matrix4.diagonal3Values(2, 2, 1);
    await t.pump();

    expect(painter(t).rows[0].centers, before);
    expect(find.byKey(const ValueKey('box-expanded-centerline')), findsNothing);
    await tapControl(t, 'box-struts-visibility');
    await tapControl(t, 'box-expanded-centerline');
    expect(painter(t).showCenterline, isFalse);
    expect(painter(t).rows[0].centers, before);
    await tapControl(t, 'box-struts-visibility');
    await tapControl(t, 'box-expanded-centerline');
    expect(painter(t).showCenterline, isTrue);
    expect(t.takeException(), isNull);
    await tapControl(t, 'box-expanded-close');
    await t.pumpWidget(const SizedBox());
  });
}

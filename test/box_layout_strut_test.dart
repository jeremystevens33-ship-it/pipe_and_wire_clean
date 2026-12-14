import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_layout_mode.dart';
import 'package:pipe_and_wire_clean/box_layout_strut.dart';
import 'package:pipe_and_wire_clean/rack_state.dart' show ConduitData;
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> enterBoxInches(WidgetTester t, double value) async {
  final whole = value.floor();
  if (whole <= 14) {
    await t.tap(find.byKey(ValueKey('box-inch-key-$whole')));
    await t.pump();
  } else {
    for (final digit in '$whole'.split('')) {
      await t.tap(find.byKey(ValueKey('box-inch-key-$digit')));
      await t.pump();
    }
  }
  if (value - whole > .001) {
    final fraction = value - whole;
    final label = fraction == .5
        ? '1/2'
        : fraction == .75
            ? '3/4'
            : '1/4';
    await t.tap(find.byKey(ValueKey('box-fraction-key-$label')));
    await t.pump();
  }
  await t.tap(find.byKey(const ValueKey('box-inch-done')));
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

Future<void> resetExpandedView(WidgetTester tester, {required bool fit}) async {
  final mode = find.byKey(const ValueKey('box-expanded-view-mode'));
  final label = find.descendant(
    of: mode,
    matching: find.text(fit ? 'Fit width' : 'Scroll view'),
  );
  for (var attempt = 0; attempt < 2; attempt++) {
    await tester.tap(mode);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    if (label.evaluate().isNotEmpty) break;
  }
  expect(label, findsOneWidget);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('pipe_and_wire/box_view'), (_) async => null);
  });
  test('Myers manufacturer examples and actual-OD clear gaps', () {
    expect(myersHubSpacingIn(4, 4), 5.75);
    expect(myersHubSpacingIn(4, 4)! - 4.5, 1.25);
    expect(myersHubSpacingIn(3, 3), 4.5);
    expect(myersHubSpacingIn(2, .75), 2 + 19 / 32);
    expect(myersHubSpacingIn(.5, .5), 1 + 9 / 16);
    expect(.840 + 1, greaterThan(myersHubSpacingIn(.5, .5)!));
    const sizes = [.5, .75, 1.0, 1.25, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0];
    for (final a in sizes) {
      for (final b in sizes) {
        expect(myersHubSpacingIn(a, b), myersHubSpacingIn(b, a));
        expect(myersHubSpacingIn(a, b), greaterThan(0));
      }
    }
    expect(myersHubSpacingIn(5, 4), isNull);
  });
  testWidgets(
      'expanded editor keeps mixed stacks, edited rows, wall datum and history',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final fullscreenCalls = <bool>[];
    const fullscreenChannel = MethodChannel('pipe_and_wire/box_view');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(fullscreenChannel, (call) async {
      fullscreenCalls.add(call.arguments as bool);
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(fullscreenChannel, null));
    await t.pumpWidget(MaterialApp(
        theme: ThemeData.dark(),
        home: BoxLayoutModeScreen(prePopulatedConduits: [
          ConduitData(size: '0.5', conduitType: BoxLayoutConduitType.emt),
          ConduitData(size: '1', conduitType: BoxLayoutConduitType.emt),
        ], preCalculatedCenterToCenter: 3)));
    await t.pump();
    await t.tap(find.text('1').first);
    await t.pump();
    await t.tap(find.text('6').first);
    await t.pump();
    await t.tap(find.text('\u2713'));
    await t.pump();
    Future<void> tap(String key) async {
      if (RegExp(r'^box-row-\d+$').hasMatch(key) &&
          find.byKey(ValueKey(key)).evaluate().isEmpty) {
        await tap('box-row-switch');
      }
      if (key == 'box-expanded-spacing-mode') {
        final control = find.byKey(ValueKey(key));
        await t.ensureVisible(control);
        await t.tap(control);
        await t.pump(const Duration(milliseconds: 400));
        final centersNotSelected =
            find.text('Show center-to-center').evaluate().isNotEmpty;
        await tap(
            centersNotSelected ? 'box-spacing-centers' : 'box-spacing-left');
        return;
      }
      if (key == 'box-expanded-settings') {
        await tap('box-expanded-rows');
        return;
      }
      if (key == 'box-row-start') key = 'box-expanded-row-start';
      if ([
            'box-expanded-strut',
            'box-expanded-row-start',
            'box-expanded-focus',
            'box-wall-offset'
          ].contains(key) &&
          find.byKey(ValueKey(key)).evaluate().isEmpty) {
        await tap('box-expanded-rows');
      }
      if (key == 'box-expanded-gap') {
        final spacing = find.byKey(const ValueKey('box-expanded-spacing-mode'));
        await t.ensureVisible(spacing);
        await t.longPress(spacing);
        await t.pump(const Duration(milliseconds: 400));
        return;
      }
      final f = find.byKey(ValueKey(key));
      await t.ensureVisible(f);
      await t.pump();
      await t.tap(f);
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
    }

    Future<void> menu(String key, String item) async {
      await tap(key);
      await tap(item);
      if (find.byKey(const ValueKey('box-inch-done')).evaluate().isNotEmpty)
        await tap('box-inch-done');
    }

    Future<void> edit(String key, double value, {bool settings = false}) async {
      if (settings) await tap('box-expanded-settings');
      await tap(key);
      await enterBoxInches(t, value);
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
    }

    dynamic painter() => t
        .widget<CustomPaint>(find.descendant(
            of: find.byKey(const ValueKey('box-expanded-drawing')),
            matching: find.byType(CustomPaint)))
        .painter as dynamic;
    Future<void> select(int i) async {
      final g = painter().g;
      final box = t.renderObject<RenderBox>(
          find.byKey(const ValueKey('box-expanded-drawing')));
      await t.tapAt(box.localToGlobal(g.center(i) as Offset));
      await t.pump();
    }

    await tap('box-expand-layout');
    expect(find.textContaining('BOX TOP'), findsNothing);
    expect(find.text('Turn phone sideways'), findsNothing);
    expect(painter().selected, greaterThanOrEqualTo(0));
    await tap('box-expanded-gap');
    expect(t.getSize(find.byKey(const ValueKey('box-inch-keypad'))).width,
        lessThanOrEqualTo(590));
    await t.tap(find.byKey(const ValueKey('box-inch-key-1')));
    await t.pump();
    expect(t.widget<Text>(find.byKey(const ValueKey('box-inch-value'))).data,
        '1\u2033');
    await t.tap(find.byKey(const ValueKey('box-fraction-key-1/2')));
    await t.pump();
    expect(t.widget<Text>(find.byKey(const ValueKey('box-inch-value'))).data,
        '1 1/2\u2033');
    await tap('box-inch-done');
    expect(painter().g.center(0).dy, lessThan(painter().g.box.bottom));
    await tap('box-expanded-strut');
    await tap('box-expanded-strut-depth-1.625');
    await tap('box-expanded-strut-plus');
    await tap('box-expanded-strut-depth-0.875');
    expect(
        t
            .widget<Text>(
                find.byKey(const ValueKey('box-expanded-strut-count')))
            .data,
        '0');
    expect(
        t
            .widget<OutlinedButton>(
                find.byKey(const ValueKey('box-expanded-strut-minus')))
            .onPressed,
        isNull);
    await tap('box-expanded-strut-plus');
    expect(find.text('Total 2 1/2\u2033'), findsOneWidget);
    await tap('box-expanded-strut-done');
    expect(painter().rows[0].row.pieces, [1.625, .875]);
    expect(painter().g.depths[0], closeTo(2.853, 1e-6));
    await menu('box-expanded-rows', 'box-row-add');
    expect(painter().g.ods.length, 4);
    expect(painter().rows[1].row.pieces, [1.625, .875]);
    await select(2); // select first pipe in row 2, reveal local size choices
    expect(find.byKey(const ValueKey('box-expanded-size-2')), findsOneWidget);
    await tap('box-expanded-size-2');
    expect(painter().pipes[2], '2\u2033');
    expect(painter().pipes[0], '1/2\u2033'); // row 1 was not changed
    await menu('box-expanded-rows', 'box-row-match');
    expect(painter().rows[1].centers, painter().rows[0].centers);
    await select(2);
    await tap('box-expanded-size-3');
    expect(painter().rows[1].centers, painter().rows[0].centers);
    await tap('box-expanded-size-2');

    await edit('box-expanded-width', 4);
    expect(t.widget<Text>(find.byKey(const ValueKey('box-expanded-hint'))).data,
        contains('width'));
    await edit('box-expanded-width', 16);
    // Free placement changes one center, keeping all other pipe centers fixed.
    Future<void> movePipe(int index, double x) async {
      final g = painter().g;
      final box = t.renderObject<RenderBox>(
          find.byKey(const ValueKey('box-expanded-drawing')));
      final viewer = t.renderObject<RenderBox>(find.byType(InteractiveViewer));
      final point =
          viewer.globalToLocal(box.localToGlobal(g.center(index) as Offset));
      if (point.dy < 25 || point.dy > viewer.size.height - 25) {
        final controller = t
            .widget<InteractiveViewer>(find.byType(InteractiveViewer))
            .transformationController!;
        controller.value = controller.value.clone()
          ..setEntry(1, 3,
              controller.value.entry(1, 3) + viewer.size.height / 2 - point.dy);
        await t.pump();
      }
      final drag =
          await t.startGesture(box.localToGlobal(g.center(index) as Offset));
      await t.pump(const Duration(milliseconds: 650));
      await drag.moveTo(box
          .localToGlobal(Offset(g.box.left + x * g.scale, g.center(index).dy)));
      await t.pump();
      expect(painter().g.centers[index],
          closeTo(x, 1 / 32)); // live update before release
      await drag.up();
      await t.pump();
    }

    await menu('box-expanded-rows',
        'box-row-1'); // long press also selects a different row
    final original = List<double>.from(painter().g.centers as List);
    await movePipe(2, original[2] + .5);
    expect(painter().g.centers[2], closeTo(original[2] + .5, 1 / 32));
    expect(painter().g.centers[3], original[3]);
    expect(painter().g.centers[0], original[0]);
    expect(find.text('Spacing \u25be'), findsOneWidget);
    await tap('box-expanded-undo');
    expect(painter().g.centers, original); // one whole drag is a single Undo
    await movePipe(2, original[2] + .5);

    await movePipe(2, original[3] - .1);
    expect(t.widget<Text>(find.byKey(const ValueKey('box-expanded-hint'))).data,
        contains('overlap in row 2'));
    expect(painter().g.centers[3], original[3]);

    await movePipe(2, original[2]);
    expect(painter().g.centers[2], closeTo(original[2], 1 / 32));
    if (find
        .byKey(const ValueKey('box-expanded-overview'))
        .evaluate()
        .isNotEmpty) await tap('box-expanded-overview');
    expect(painter().selected, greaterThanOrEqualTo(0));
    await edit('box-row-start', 0, settings: true);
    expect(t.widget<Text>(find.byKey(const ValueKey('box-expanded-hint'))).data,
        contains('overlap'));
    await edit('box-row-start', 5, settings: true);
    expect(find.byKey(const ValueKey('box-wall-offset')), findsNothing);
    final backMarks = List<double>.from(painter().depthMarks as List);
    final leftMarks = List<double>.from(painter().g.centers as List);
    final physicalDepths = List<double>.from(painter().g.depths as List);
    expect(painter().reference.toString(), endsWith('.boxBack'));
    await tap('box-expanded-reference');
    expect(painter().reference.toString(), endsWith('.strutFace'));
    for (var i = 0; i < 4; i++) {
      expect(painter().depthMarks[i], closeTo(painter().g.ods[i] / 2, 1e-8));
    }
    expect(painter().depthMarks[2], closeTo(1.0985, 1e-8)); // row 2's own face
    expect(painter().g.centers, leftMarks);
    expect(painter().g.depths, physicalDepths);
    await tap('box-expanded-reference');
    expect(painter().reference.toString(), endsWith('.wall'));
    for (var i = 0; i < 4; i++) {
      expect(painter().depthMarks[i], closeTo(backMarks[i], 1e-8));
    }
    expect(painter().g.centers, leftMarks);
    expect(painter().g.depths, physicalDepths);
    expect(painter().reference.toString(), contains('wall'));
    expect(painter().g.wallOffset, 0);
    await edit('box-expanded-depth', 4);
    expect(t.widget<Text>(find.byKey(const ValueKey('box-expanded-hint'))).data,
        contains('beyond'));
    await edit('box-expanded-depth', 16);
    await menu('box-expanded-rows', 'box-row-add');
    expect(painter().g.ods.length, 6); // all rows stay in the continuous canvas
    await menu('box-expanded-rows', 'box-rows-previous');
    await menu('box-expanded-rows', 'box-rows-next');
    await menu('box-expanded-rows', 'box-rows-previous');
    await resetExpandedView(t, fit: false);
    expect(painter().g.ods.length, 6);
    final viewerFinder = find.byType(InteractiveViewer);
    final viewer = t.renderObject<RenderBox>(viewerFinder);
    final controller =
        t.widget<InteractiveViewer>(viewerFinder).transformationController!;
    expect(t.getSize(find.byKey(const ValueKey('box-expanded-drawing'))).height,
        greaterThan(viewer.size.height));
    final before = controller.value.entry(1, 3);
    final from = viewer.localToGlobal(Offset(20, viewer.size.height * .3));
    final to = viewer.localToGlobal(Offset(20, viewer.size.height * .8));
    await t.dragFrom(from, to - from);
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(controller.value.entry(1, 3), greaterThan(before + 30));
    await t.dragFrom(from, to - from);
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    final fullDrawing = t.renderObject<RenderBox>(
        find.byKey(const ValueKey('box-expanded-drawing')));
    var thirdCenter = viewer.globalToLocal(
        fullDrawing.localToGlobal(painter().g.center(4) as Offset));
    for (var attempt = 0; attempt < 10 && thirdCenter.dy < 0; attempt++) {
      await t.dragFrom(from, to - from);
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      thirdCenter = viewer.globalToLocal(
          fullDrawing.localToGlobal(painter().g.center(4) as Offset));
    }
    expect(thirdCenter.dy, inInclusiveRange(0, viewer.size.height));

    final after = controller.value.entry(1, 3);
    await t.dragFrom(to, from - to);
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(controller.value.entry(1, 3), lessThan(after - 30));
    expect(painter().g.ods.length, 6);
    await resetExpandedView(t, fit: true);
    expect(painter().g.ods.length, 6);
    await tap('box-expanded-close');
    expect(find.text('Saved to MR 1, including all rows. Tap MR to reopen.'),
        findsOneWidget);
    expect(fullscreenCalls.first, isTrue);
    expect(fullscreenCalls.last, isFalse);
    final savedNotice = t.widget<SnackBar>(find.byType(SnackBar));
    expect(savedNotice.duration, const Duration(seconds: 10));
    expect((savedNotice.content as Text).style!.fontSize, 18);

    await t.ensureVisible(find.text('#'));
    await t.pump();
    await t.tap(find.text('#'));
    await t.pump();
    await t.ensureVisible(find.text('MR'));
    await t.pump();
    await t.tap(find.text('MR'));
    await t.pump();
    await tap('box-expand-layout');
    await resetExpandedView(t, fit: true);
    expect(painter().g.ods.length, 6);
    expect(painter().g.wallOffset, 0);
    expect(painter().rows[1].row.pieces, [1.625, .875]);
    expect(painter().pipes[2], '2\u2033');
    expect(painter().rows[1].row.customCenters, isTrue);
    expect(painter().rows[1].centers[0], closeTo(original[2], 1 / 32));

    await menu('box-expanded-rows', 'box-row-remove');
    expect(painter().rows.length, 2);
    await edit('box-expanded-gap', 2);
    expect(painter().rows[1].row.customCenters, isFalse);
    expect(find.text('Gap varies'), findsNothing);
    await edit('box-expanded-width', 48);
    await edit('box-expanded-depth', 48);
    await resetExpandedView(t, fit: false);
    final largeViewer = t.getSize(find.byType(InteractiveViewer));
    final largeCanvas =
        t.getSize(find.byKey(const ValueKey('box-expanded-drawing')));
    expect(largeCanvas.width, greaterThan(largeViewer.width));
    expect(largeCanvas.height, greaterThan(largeViewer.height));
    await resetExpandedView(t, fit: true);
    expect(t.getSize(find.byKey(const ValueKey('box-expanded-drawing'))).width,
        t.getSize(find.byType(InteractiveViewer)).width);
    expect(t.getSize(find.byKey(const ValueKey('box-expanded-drawing'))).height,
        greaterThanOrEqualTo(t.getSize(find.byType(InteractiveViewer)).height));
    expect(painter().g.width, 48);
    expect(painter().g.depth, 48);

    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
  });

  testWidgets(
      'large bottom-up drawing shows all center marks and optional pipe inspection',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.runAsync(() async {
      final font = File('C:/Windows/Fonts/segoeui.ttf');
      await (FontLoader('BoxPreview')
            ..addFont(
                Future.value(ByteData.sublistView(await font.readAsBytes()))))
          .load();
      await (FontLoader('MaterialIcons')
            ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
          .load();
    });
    final capture = GlobalKey();
    await t.pumpWidget(MaterialApp(
        theme: ThemeData.dark().copyWith(
            textTheme:
                ThemeData.dark().textTheme.apply(fontFamily: 'BoxPreview')),
        builder: (context, child) =>
            RepaintBoundary(key: capture, child: child!),
        home: BoxLayoutModeScreen(prePopulatedConduits: [
          for (final size in ['1', '1', '1 1/4', '1 1/4', '2'])
            ConduitData(size: size, conduitType: BoxLayoutConduitType.emt)
        ], preCalculatedCenterToCenter: 3)));
    await t.pump();
    await t.tap(find.text('1').first);
    await t.pump();
    await t.tap(find.text('6').first);
    await t.pump();
    await t.tap(find.text('\u2713'));
    await t.pump();
    Future<void> tap(String key) async {
      if (RegExp(r'^box-row-\d+$').hasMatch(key) &&
          find.byKey(ValueKey(key)).evaluate().isEmpty) {
        await tap('box-row-switch');
      }
      if (key == 'box-expanded-spacing-mode') {
        final control = find.byKey(ValueKey(key));
        await t.ensureVisible(control);
        await t.tap(control);
        await t.pump(const Duration(milliseconds: 400));
        final centersNotSelected =
            find.text('Show center-to-center').evaluate().isNotEmpty;
        await tap(
            centersNotSelected ? 'box-spacing-centers' : 'box-spacing-left');
        return;
      }
      if (key == 'box-expanded-settings') {
        await tap('box-expanded-rows');
        return;
      }
      if (key == 'box-row-start') key = 'box-expanded-row-start';
      if ([
            'box-expanded-strut',
            'box-expanded-row-start',
            'box-expanded-focus',
            'box-wall-offset'
          ].contains(key) &&
          find.byKey(ValueKey(key)).evaluate().isEmpty) {
        await tap('box-expanded-rows');
      }
      if (key == 'box-expanded-gap') {
        final spacing = find.byKey(const ValueKey('box-expanded-spacing-mode'));
        await t.ensureVisible(spacing);
        await t.longPress(spacing);
        await t.pump(const Duration(milliseconds: 400));
        return;
      }
      final f = find.byKey(ValueKey(key));
      await t.ensureVisible(f);
      await t.pump();
      await t.tap(f);
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
    }

    dynamic painter() => t
        .widget<CustomPaint>(find.descendant(
            of: find.byKey(const ValueKey('box-expanded-drawing')),
            matching: find.byType(CustomPaint)))
        .painter as dynamic;
    Future<void> captureImage(String name) async {
      await t.pump();
      await t.runAsync(() async {
        final image = await (capture.currentContext!.findRenderObject()!
                as RenderRepaintBoundary)
            .toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('build/box_layout_qa/$name.png');
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    await captureImage('main_results_readable');
    await tap('box-expand-layout');
    await tap('box-expanded-strut');
    await tap('box-expanded-strut-depth-1.625');
    await tap('box-expanded-strut-plus');
    await tap('box-expanded-strut-depth-0.875');
    expect(
        t
            .widget<Text>(
                find.byKey(const ValueKey('box-expanded-strut-count')))
            .data,
        '0');
    expect(
        t
            .widget<OutlinedButton>(
                find.byKey(const ValueKey('box-expanded-strut-minus')))
            .onPressed,
        isNull);
    await tap('box-expanded-strut-plus');
    await tap('box-expanded-strut-done');
    await tap('box-expanded-depth');
    await captureImage('compact_inches_keypad');
    await enterBoxInches(t, 8);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(painter().pipes,
        ['1\u2033', '1\u2033', '1 1/4\u2033', '1 1/4\u2033', '2\u2033']);
    final drawing = find.byKey(const ValueKey('box-expanded-drawing'));
    expect(t.getSize(drawing).height, greaterThan(220));
    expect(painter().selected, greaterThanOrEqualTo(0));
    await tap('box-expanded-help');
    expect(find.byKey(const ValueKey('box-expanded-tips')), findsOneWidget);
    expect(t.getSize(find.byKey(const ValueKey('box-expanded-tips'))).height,
        greaterThan(300));
    await captureImage('expanded_show_tips');
    await tap('box-expanded-tips-close');
    expect(find.byKey(const ValueKey('box-expanded-tips')), findsNothing);
    await captureImage('overview_bottom_up');
    await tap('box-expanded-rows');
    await tap('box-row-add');
    await tap('box-inch-done');
    expect(painter().g.ods.length, 10);
    await captureImage('two_rows_bottom_up');
    await tap('box-expanded-reference');
    await captureImage('two_rows_strut_face');
    await tap('box-expanded-reference');
    await tap('box-expanded-reference');
    final g = painter().g;
    final box = t.renderObject<RenderBox>(drawing);
    await t.tapAt(box.localToGlobal(g.center(5) as Offset));
    await t.pump();
    expect(painter().selected, 5);
    expect(find.byKey(const ValueKey('box-expanded-selected-depth')), findsNothing);
    expect(t.widget<Text>(find.byKey(const ValueKey('box-expanded-selected'))).data,
        contains('Row 2 · Pipe 1'));
    expect(find.byKey(const ValueKey('box-expanded-size-5')), findsNothing);
    expect(find.byKey(const ValueKey('box-expanded-size-6')), findsNothing);
    expect(t.getCenter(find.byKey(const ValueKey('box-expanded-selected'))).dx,
        lessThan(t.getCenter(drawing).dx)); // bottom in rotated screen

    final status = find.byKey(const ValueKey('box-expanded-selected'));
    final pipeEditor = find.byKey(const ValueKey('box-expanded-pipe-controls'));
    expect(find.ancestor(of: status, matching: pipeEditor), findsNothing);
    expect(painter().widthDimensionY, greaterThan(painter().boxBackLabelPosition.dy));

    final pipeControls = [
      'box-expanded-center',
      for (final size in [
        '1/2', '3/4', '1', '1 1/4', '1 1/2', '2', '2 1/2', '3', '3 1/2', '4',
      ]) 'box-expanded-size-$size',
      'box-expanded-remove',
      'box-expanded-overview',
    ].map((key) => t.getRect(find.byKey(ValueKey(key)))).toList();
    expect(pipeControls.first.height, greaterThan(pipeControls[1].height));
    for (var i = 1; i < pipeControls.length; i++) {
      expect(pipeControls[i].width, closeTo(pipeControls[1].width, .01));
      expect(pipeControls[i].height, closeTo(pipeControls[1].height, .01));
      expect(pipeControls[i].top - pipeControls[i - 1].bottom, closeTo(5, .01));
    }

    await tap('box-expanded-size-1 1/2');
    expect(painter().pipes[5], '1 1/2\u2033');
    final unchangedCenters = List<double>.from(painter().g.centers as List);
    await captureImage('pipe_edit_bottom_up');
    final boxBackDepth = painter().depthMarks[5] as double;
    await tap('box-expanded-reference');
    expect(painter().depthMarks[5], lessThan(boxBackDepth));
    expect(painter().g.centers, unchangedCenters);
    await captureImage('selected_strut_face_white_tick');
    await tap('box-expanded-reference');
    await tap('box-expanded-reference');
    await tap('box-expanded-overview');
    expect(find.byKey(const ValueKey('box-expanded-selected')), findsNothing);
    await tap('box-expanded-rows');
    await tap('box-row-add');
    await tap('box-inch-done');
    await captureImage('three_rows_scroll');
    await resetExpandedView(t, fit: true);
    await captureImage('three_rows_fit_all');

    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
  });
  testWidgets(
      'tap empty row space previews a pipe and commits its size at that center',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(
        theme: ThemeData.dark(),
        home: BoxLayoutModeScreen(prePopulatedConduits: [
          ConduitData(size: '3/4', conduitType: BoxLayoutConduitType.emt),
          ConduitData(size: '1', conduitType: BoxLayoutConduitType.emt),
        ], preCalculatedCenterToCenter: 3)));
    await t.pump();
    await t.tap(find.text('1').first);
    await t.pump();
    await t.tap(find.text('6').first);
    await t.pump();
    await t.tap(find.text('\u2713'));
    await t.pump();
    Future<void> tap(String key) async {
      if (RegExp(r'^box-row-\d+$').hasMatch(key) &&
          find.byKey(ValueKey(key)).evaluate().isEmpty) {
        await tap('box-row-switch');
      }
      if (key == 'box-expanded-spacing-mode') {
        final control = find.byKey(ValueKey(key));
        await t.ensureVisible(control);
        await t.tap(control);
        await t.pump(const Duration(milliseconds: 400));
        final centersNotSelected =
            find.text('Show center-to-center').evaluate().isNotEmpty;
        await tap(
            centersNotSelected ? 'box-spacing-centers' : 'box-spacing-left');
        return;
      }
      if (key == 'box-expanded-settings') {
        await tap('box-expanded-rows');
        return;
      }
      if (key == 'box-row-start') key = 'box-expanded-row-start';
      if ([
            'box-expanded-strut',
            'box-expanded-row-start',
            'box-expanded-focus',
            'box-wall-offset'
          ].contains(key) &&
          find.byKey(ValueKey(key)).evaluate().isEmpty) {
        await tap('box-expanded-rows');
      }
      if (key == 'box-expanded-gap') {
        final spacing = find.byKey(const ValueKey('box-expanded-spacing-mode'));
        await t.ensureVisible(spacing);
        await t.longPress(spacing);
        await t.pump(const Duration(milliseconds: 400));
        return;
      }
      final f = find.byKey(ValueKey(key));
      await t.ensureVisible(f);
      await t.pump();
      await t.tap(f);
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
    }

    dynamic painter() => t
        .widget<CustomPaint>(find.descendant(
            of: find.byKey(const ValueKey('box-expanded-drawing')),
            matching: find.byType(CustomPaint)))
        .painter as dynamic;
    await tap('box-expand-layout');
    final g = painter().g;
    final old = List<double>.from(g.centers as List);
    final drawing = t.renderObject<RenderBox>(
        find.byKey(const ValueKey('box-expanded-drawing')));
    await t.tapAt(
        drawing.localToGlobal(Offset(g.box.left + 14 * g.scale, g.y(.5))));
    await t.pump();
    expect(painter().g.ods.length, 2);
    expect(painter().pendingCenter, isNotNull);
    expect(find.text('New pipe'), findsOneWidget);
    await tap('box-expanded-size-3/4');
    expect(painter().g.ods.length, 3);
    expect(painter().g.centers.take(2).toList(), old);
    expect(painter().g.centers.last, 14);
    expect(painter().pendingCenter, isNull);
    expect(painter().pipes.last, '3/4\u2033');
    await tap('box-expanded-rows');
    await tap('box-row-add');
    await tap('box-inch-done');
    await tap('box-expanded-gap');
    await enterBoxInches(t, 3);
    final otherRow = List<double>.from(painter().rows[1].centers as List);
    final g2 = painter().g;
    final drawing2 = t.renderObject<RenderBox>(
        find.byKey(const ValueKey('box-expanded-drawing')));
    await t.tapAt(drawing2
        .localToGlobal(Offset(g2.box.left + 14.875 * g2.scale, g2.y(.5))));
    await t.pump();
    expect(find.text('New pipe'), findsOneWidget);
    await tap('box-expanded-size-1/2');
    expect(painter().rows[0].centers.take(2).toList(), old);
    expect(painter().rows[0].centers[2], 14);
    expect(painter().rows[0].centers[3], 14.875);
    expect(painter().rows[1].centers, otherRow);

    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'offset mode preserves the stack and uses offset plus outside radius',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(
        theme: ThemeData.dark(),
        home: BoxLayoutModeScreen(prePopulatedConduits: [
          ConduitData(size: '0.5', conduitType: BoxLayoutConduitType.emt),
          ConduitData(size: '2', conduitType: BoxLayoutConduitType.emt),
        ], preCalculatedCenterToCenter: 5)));
    await t.pump();
    expect(find.byKey(const ValueKey('box-main-tips-text')), findsNothing);
    expect(find.text('Enter total box width'), findsOneWidget);
    Future<void> tap(String key) async {
      if (RegExp(r'^box-row-\d+$').hasMatch(key) &&
          find.byKey(ValueKey(key)).evaluate().isEmpty) {
        await tap('box-row-switch');
      }
      if (key == 'box-expanded-spacing-mode') {
        final control = find.byKey(ValueKey(key));
        await t.ensureVisible(control);
        await t.tap(control);
        await t.pump(const Duration(milliseconds: 400));
        final centersNotSelected =
            find.text('Show center-to-center').evaluate().isNotEmpty;
        await tap(
            centersNotSelected ? 'box-spacing-centers' : 'box-spacing-left');
        return;
      }
      if (key == 'box-expanded-settings') {
        await tap('box-expanded-rows');
        return;
      }
      if (key == 'box-row-start') key = 'box-expanded-row-start';
      if ([
            'box-expanded-strut',
            'box-expanded-row-start',
            'box-expanded-focus',
            'box-wall-offset'
          ].contains(key) &&
          find.byKey(ValueKey(key)).evaluate().isEmpty) {
        await tap('box-expanded-rows');
      }
      if (key == 'box-expanded-gap') {
        final spacing = find.byKey(const ValueKey('box-expanded-spacing-mode'));
        await t.ensureVisible(spacing);
        await t.longPress(spacing);
        await t.pump(const Duration(milliseconds: 400));
        return;
      }
      final f = find.byKey(ValueKey(key));
      await t.ensureVisible(f);
      await t.pump();
      await t.tap(f);
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
    }

    await tap('box-main-tips-toggle');
    expect(t.widget<Text>(find.byKey(const ValueKey('box-main-tips-text'))).data,
        startsWith('Total spans the outside edge of the first conduit'));
    await tap('box-main-tips-toggle');
    expect(find.byKey(const ValueKey('box-main-tips-text')), findsNothing);
    await t.tap(find.text('12'));
    await t.pump();
    await t.tap(find.text('\u2713'));
    await t.pump();
    await tap('box-strut-button');
    await tap('box-strut-depth-1.625');
    await tap('box-strut-plus');
    await tap('box-support-offset');
    await tap('box-offset-height');
    await enterBoxInches(t, 2.5);
    expect(find.text('Offset height 2 1/2\u2033'), findsOneWidget);
    await tap('box-strut-done');
    expect(t.widget<Text>(find.byKey(const ValueKey('box-back-depth-0'))).data,
        '2 7/8"');
    expect(t.widget<Text>(find.byKey(const ValueKey('box-back-depth-1'))).data,
        '3 5/8"');
    await tap('box-expand-layout');
    dynamic painter() => t
        .widget<CustomPaint>(find.descendant(
            of: find.byKey(const ValueKey('box-expanded-drawing')),
            matching: find.byType(CustomPaint)))
        .painter as dynamic;
    expect(painter().rows[0].row.useOffset, isTrue);
    expect(painter().rows[0].row.pieces, [1.625]);
    expect(painter().g.depths[0], closeTo(2.853, 1e-8));
    await tap('box-expanded-strut');
    await tap('box-expanded-support-strut');
    await tap('box-expanded-strut-done');
    expect(painter().g.depths[0], closeTo(1.978, 1e-8));
    await tap('box-expanded-strut');
    await tap('box-expanded-support-offset');
    await tap('box-expanded-strut-done');
    expect(painter().g.depths[0], closeTo(2.853, 1e-8));
    await tap('box-expanded-close');
    await t.ensureVisible(find.text('#'));
    await t.pump();
    await t.tap(find.text('#'));
    await t.pump();
    await t.ensureVisible(find.text('MR'));
    await t.pump();
    await t.tap(find.text('MR'));
    await t.pump();
    await tap('box-expand-layout');
    expect(painter().rows[0].row.useOffset, isTrue);
    expect(painter().g.depths[0], closeTo(2.853, 1e-8));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'Fit width preserves horizontal bounds and depth scrolls without shrinking the rows',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final capture = GlobalKey();
    await t.pumpWidget(MaterialApp(
        theme: ThemeData.dark().copyWith(
            textTheme:
                ThemeData.dark().textTheme.apply(fontFamily: 'BoxPreview')),
        builder: (context, child) =>
            RepaintBoundary(key: capture, child: child!),
        home: BoxLayoutModeScreen(prePopulatedConduits: [
          for (final size in [
            '1',
            '1 1/4',
            '1 1/4',
            '1',
            '1',
            '1 1/2',
            '2',
            '3',
            '2'
          ])
            ConduitData(size: size, conduitType: BoxLayoutConduitType.emt)
        ], preCalculatedCenterToCenter: 3.5)));
    await t.pump();
    await t.tap(find.text('3').first);
    await t.pump();
    await t.tap(find.text('6').first);
    await t.pump();
    await t.tap(find.text('\u2713'));
    await t.pump();
    Future<void> tap(String key) async {
      if (RegExp(r'^box-row-\d+$').hasMatch(key) &&
          find.byKey(ValueKey(key)).evaluate().isEmpty) {
        await tap('box-row-switch');
      }
      if (key == 'box-expanded-spacing-mode') {
        final control = find.byKey(ValueKey(key));
        await t.ensureVisible(control);
        await t.tap(control);
        await t.pump(const Duration(milliseconds: 400));
        final centersNotSelected =
            find.text('Show center-to-center').evaluate().isNotEmpty;
        await tap(
            centersNotSelected ? 'box-spacing-centers' : 'box-spacing-left');
        return;
      }
      if (key == 'box-expanded-settings') {
        await tap('box-expanded-rows');
        return;
      }
      if (key == 'box-row-start') key = 'box-expanded-row-start';
      if ([
            'box-expanded-strut',
            'box-expanded-row-start',
            'box-expanded-focus',
            'box-wall-offset'
          ].contains(key) &&
          find.byKey(ValueKey(key)).evaluate().isEmpty) {
        await tap('box-expanded-rows');
      }
      if (key == 'box-expanded-gap') {
        final spacing = find.byKey(const ValueKey('box-expanded-spacing-mode'));
        await t.ensureVisible(spacing);
        await t.longPress(spacing);
        await t.pump(const Duration(milliseconds: 400));
        return;
      }
      final f = find.byKey(ValueKey(key));
      await t.ensureVisible(f);
      await t.pump();
      await t.tap(f);
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
    }

    dynamic painter() => t
        .widget<CustomPaint>(find.descendant(
            of: find.byKey(const ValueKey('box-expanded-drawing')),
            matching: find.byType(CustomPaint)))
        .painter as dynamic;
    await tap('box-expand-layout');
    await tap('box-expanded-depth');
    await enterBoxInches(t, 36);
    await tap('box-expanded-strut');
    await tap('box-expanded-strut-depth-1.625');
    await tap('box-expanded-strut-plus');
    await tap('box-expanded-strut-depth-0.875');
    await tap('box-expanded-strut-plus');
    await tap('box-expanded-strut-done');
    await tap('box-expanded-rows');
    await tap('box-row-add');
    await enterBoxInches(t, 7);
    final centers = List<double>.from(painter().g.centers as List);
    final depths = List<double>.from(painter().g.depths as List);
    await tap('box-expanded-focus');
    expect(painter().g.ods.length, 9);
    expect(painter().rows.length, 2);
    expect(painter().g.centers, centers.skip(9).toList());
    expect(painter().g.depths, depths.skip(9).toList());
    await t.runAsync(() async {
      final image = await (capture.currentContext!.findRenderObject()!
              as RenderRepaintBoundary)
          .toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/box_layout_qa/focus_row_oct31.png')
          .writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });

    await resetExpandedView(t, fit: true);
    expect(painter().g.ods.length, 18);
    final controller = t
        .widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .transformationController!;
    void checkBounds() {
      final viewer = t.renderObject<RenderBox>(find.byType(InteractiveViewer));
      final drawing = t.renderObject<RenderBox>(
          find.byKey(const ValueKey('box-expanded-drawing')));
      final g = painter().g;
      expect(controller.value.getMaxScaleOnAxis(), 1);
      expect(controller.value.entry(0, 3), 0);
      for (var i = 0; i < g.ods.length; i++) {
        final point =
            viewer.globalToLocal(drawing.localToGlobal(g.center(i) as Offset));
        final radius = g.ods[i] * g.scale / 2;
        expect(point.dx - radius, greaterThanOrEqualTo(0));
        expect(point.dx + radius, lessThanOrEqualTo(viewer.size.width));
        // Additional rows may extend vertically; width must always fit.
        expect(g.scale, closeTo((viewer.size.width - 144) / 36, 1e-6));
      }
    }

    checkBounds();
    expect(painter().measurementLabelIndices.length, lessThanOrEqualTo(18));
    controller.value = Matrix4.diagonal3Values(1.8, 1.8, 1)
      ..setEntry(0, 3, -120)
      ..setEntry(1, 3, -40);
    await t.pump();
    await resetExpandedView(t, fit: true);
    checkBounds(); // repeated action always refits
    await t.runAsync(() async {
      final image = await (capture.currentContext!.findRenderObject()!
              as RenderRepaintBoundary)
          .toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/box_layout_qa/fit_all_36_oct31.png')
          .writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
    await resetExpandedView(t, fit: false);
    expect(
        find.byKey(const ValueKey('box-expanded-tips-toggle')), findsNothing);
    expect(t.getSize(find.byKey(const ValueKey('box-expanded-drawing'))).width,
        greaterThan(t.getSize(find.byType(InteractiveViewer)).width));
    expect(painter().g.centers, centers);
    expect(painter().g.depths, depths);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'first-time tips follow the input step and stay collapsed when requested',
      (t) async {
    await t.pumpWidget(const MaterialApp(home: BoxLayoutModeScreen()));
    await t.pump();
    expect(find.text('Strut'), findsOneWidget);
    expect(find.text('Pipe'), findsOneWidget);
    expect(find.byKey(const ValueKey('box-main-offset-button')), findsNothing);
    final tips = find.byKey(const ValueKey('box-main-tips-text'));
    expect(tips, findsNothing);
    await t.ensureVisible(find.byKey(const ValueKey('box-main-tips-toggle')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('box-main-tips-toggle')));
    await t.pump();
    expect(t.widget<Text>(tips).data, contains('conduit type'));
    await t.ensureVisible(find.text('#'));
    await t.pump();
    await t.tap(find.text('#'));
    await t.pump();
    expect(t.widget<Text>(tips).data, contains('how many conduits'));
    await t.ensureVisible(find.text('8'));
    await t.tap(find.text('8'));
    await t.pump();
    final entry =
        t.widget<Text>(find.byKey(const ValueKey('box-active-input-value')));
    expect(entry.data, contains('8'));
    expect(entry.style!.color, Colors.greenAccent);
    expect(entry.style!.fontSize, 19);

    await t.ensureVisible(find.byKey(const ValueKey('box-main-tips-toggle')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('box-main-tips-toggle')));
    await t.pump();
    expect(tips, findsNothing);
    await t.ensureVisible(find.text('EMT'));
    await t.pump();
    await t.tap(find.text('EMT'));
    await t.pump();
    expect(tips, findsNothing);
    await t.ensureVisible(find.byKey(const ValueKey('box-main-tips-toggle')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('box-main-tips-toggle')));
    await t.pump();
    expect(t.widget<Text>(tips).data, contains('actual outside diameter'));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });

  for (final profile in [
    (const Size(320, 568), 1.0, 42.0, true),
    (const Size(360, 640), 1.3, 42.0, false),
    (const Size(375, 667), 1.3, 20.0, false),
  ]) {
    testWidgets('expanded toolbar and menu fit small phone ' + profile.$1.toString() + ' text ' + profile.$2.toString(),
        (t) async {
      t.view.physicalSize = profile.$1;
      t.view.devicePixelRatio = 1;
      t.view.padding = FakeViewPadding(top: profile.$3);
      addTearDown(t.view.resetPadding);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(profile.$2)),
          child: child!),
        home: BoxLayoutModeScreen(prePopulatedConduits: [
          ConduitData(size: '0.5', conduitType: BoxLayoutConduitType.emt),
          ConduitData(size: '2', conduitType: BoxLayoutConduitType.emt),
        ], preCalculatedCenterToCenter: 5, prePopulatedStrutDepth: 1.625),
      ));
      await t.pump();
      Future<void> tap(Finder control) async {
        await t.ensureVisible(control);
        await t.pump();
        await t.tap(control);
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
      }
      await tap(find.text('12'));
      await tap(find.text('✓'));
      for (final label in ['Top row', 'Bot row']) {
        final legend = find.byKey(ValueKey('box-legend-$label'));
        final paragraph = t.renderObject<RenderParagraph>(legend);
        final first = paragraph.getOffsetForCaret(
            const TextPosition(offset: 0), Rect.zero);
        final last = paragraph.getOffsetForCaret(TextPosition(
            offset: paragraph.text.toPlainText().length - 1), Rect.zero);
        expect(last.dy, closeTo(first.dy, .01), reason: '$label must stay on one line');
      }
      await tap(find.byKey(const ValueKey('box-expand-layout')));
      final scroll = find.byKey(const ValueKey('box-expanded-view-mode'));
      for (final key in ['box-struts-visibility', 'box-expanded-view-mode',
          'box-expanded-undo', 'box-expanded-close', 'box-expanded-help',
          'box-expanded-print']) {
        final control = find.byKey(ValueKey(key));
        expect(control.hitTestable(), findsOneWidget);
        final screen = Offset.zero & profile.$1;
        expect(screen.contains(t.getCenter(control)), isTrue);
      }
      final toolbar = find.byKey(const ValueKey('box-expanded-toolbar'));
      for (final key in ['box-expanded-width', 'box-expanded-depth',
          'box-expanded-spacing-mode', 'box-expanded-rows', 'box-expanded-view-mode',
          'box-expanded-select', 'box-expanded-print', 'box-expanded-reference',
          'box-expanded-close']) {
        final control = find.byKey(ValueKey(key));
        expect(control.hitTestable(), findsOneWidget);
        expect(find.ancestor(of: control, matching: toolbar), findsOneWidget);
        expect(find.ancestor(of: control, matching: find.byType(SingleChildScrollView)), findsNothing);
      }
      Rect bounds(String key) => t.getRect(find.byKey(ValueKey(key)));
      final textControls = [
        'box-struts-visibility', 'box-expanded-width', 'box-expanded-depth',
        'box-expanded-spacing-mode', 'box-expanded-rows',
        'box-expanded-view-mode', 'box-expanded-select',
      ].map(bounds).toList();
      final iconControls = [
        'box-expanded-reference', 'box-expanded-undo', 'box-expanded-close',
      ].map(bounds).toList();
      for (final group in [textControls, iconControls]) {
        for (final rect in group) {
          expect(rect.height, closeTo(group.first.height, .01));
        }
      }
      final controls = [...textControls, ...iconControls];
      for (var i = 1; i < controls.length; i++) {
        expect(controls[i].top - controls[i - 1].bottom, closeTo(5, .01));
      }

      final paint = find.descendant(
        of: find.byKey(const ValueKey('box-expanded-drawing')),
        matching: find.byType(CustomPaint),
      );
      final dynamic painter = t.widget<CustomPaint>(paint).painter;
      final drawing = t.renderObject<RenderBox>(paint);
      final boxCenter = drawing.localToGlobal(painter.g.box.center as Offset);
      expect(boxCenter.dy, closeTo(profile.$1.height / 2, .01));

      await t.tapAt(drawing.localToGlobal(painter.g.center(0) as Offset));
      await t.pump();
      final pipeRow = find.byKey(const ValueKey('box-expanded-pipe-controls'));
      expect(pipeRow, findsOneWidget);
      expect(find.byKey(const ValueKey('box-expanded-selected-depth')), findsNothing);
      for (final key in ['box-expanded-center', 'box-expanded-remove', 'box-expanded-overview']) {
        final control = find.byKey(ValueKey(key));
        expect(control.hitTestable(), findsOneWidget);
        expect((Offset.zero & profile.$1).contains(t.getBottomRight(control)), isTrue);
      }
      final sizeStrip = find.descendant(of: pipeRow, matching: find.byType(SingleChildScrollView));
      final position = find.byKey(const ValueKey('box-expanded-center'));
      expect(find.ancestor(of: position, matching: sizeStrip), findsOneWidget);
      final lastSize = find.byKey(const ValueKey('box-expanded-size-4'));
      final scrollable = find.descendant(
        of: sizeStrip,
        matching: find.byType(Scrollable),
      );
      final horizontal = t.state<ScrollableState>(scrollable).position;
      if (profile.$4) {
        expect(horizontal.maxScrollExtent, greaterThan(0));
        await t.drag(sizeStrip, const Offset(0, -360));
        await t.pump(const Duration(milliseconds: 500));
        expect(position.hitTestable(), findsNothing);
      } else {
        expect(horizontal.maxScrollExtent, closeTo(0, .01));
      }
      expect(lastSize.hitTestable(), findsOneWidget);

      await tap(find.byKey(const ValueKey('box-expanded-overview')));

      final reference = find.byKey(const ValueKey('box-expanded-reference'));
      final done = find.byKey(const ValueKey('box-expanded-close'));
      expect(find.descendant(of: reference, matching: find.byIcon(Icons.height)),
          findsOneWidget);
      expect(find.descendant(of: done, matching: find.byIcon(Icons.check)),
          findsOneWidget);
      expect(find.byKey(const ValueKey('box-expanded-corners')), findsNothing);

      final pw = find.byKey(const ValueKey('box-expanded-print'));
      final help = find.byKey(const ValueKey('box-expanded-help'));
      final undo = find.byKey(const ValueKey('box-expanded-undo'));
      expect(t.getCenter(undo).dy, lessThan(t.getCenter(pw).dy));
      expect(t.getCenter(pw).dy, lessThan(t.getCenter(help).dy));
      expect(find.text('Fit width'), findsOneWidget);
      expect(find.text('Scroll view'), findsNothing);
      await tap(scroll);
      expect(find.text('Scroll view'), findsOneWidget);
      await tap(scroll);
      expect(find.text('Fit width'), findsOneWidget);

      await tap(find.byKey(const ValueKey('box-expanded-rows')));
      final cancel = find.byKey(const ValueKey('box-expanded-menu-cancel'));
      expect(cancel.hitTestable(), findsOneWidget);
      expect(find.ancestor(of: cancel, matching: find.byType(SingleChildScrollView)), findsNothing);
      expect(t.widget<Text>(find.text('+ Add row (copy selected)')).style!.fontSize, 18);
      await tap(cancel);
      await tap(scroll);
      expect(t.takeException(), isNull);
      await tap(find.byKey(const ValueKey('box-expanded-close')));
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('rack import carries strut depth into centers and shared setup',
      (t) async {
    t.view.physicalSize = const Size(430, 932);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(
        home: BoxLayoutModeScreen(prePopulatedConduits: [
      ConduitData(size: '0.5', conduitType: BoxLayoutConduitType.emt),
      ConduitData(size: '2', conduitType: BoxLayoutConduitType.emt),
    ], preCalculatedCenterToCenter: 5, prePopulatedStrutDepth: 2.5)));
    await t.pump();
    expect(find.byKey(const ValueKey('box-main-tips-text')), findsNothing);
    expect(find.text('Enter total box width'), findsOneWidget);
    expect((t.widget<Container>(find.byKey(const ValueKey('box-layout-total')))
        .decoration! as BoxDecoration).color, Colors.black);
    expect(find.textContaining('Suggested Min Box'), findsNothing);
    await t.tap(find.text('12'));
    await t.pump();
    await t.tap(find.text('✓'));
    await t.pump();
    expect(t.widget<Text>(find.byKey(const ValueKey('box-back-depth-0'))).data,
        '2 7/8"');
    expect(t.widget<Text>(find.byKey(const ValueKey('box-back-depth-1'))).data,
        '3 5/8"');
    Future<void> tap(String key) async {
      final control = find.byKey(ValueKey(key));
      await t.ensureVisible(control);
      await t.tap(control);
      await t.pump(const Duration(milliseconds: 400));
    }
    await tap('box-expand-layout');
    dynamic painter() => t.widget<CustomPaint>(find.descendant(
        of: find.byKey(const ValueKey('box-expanded-drawing')),
        matching: find.byType(CustomPaint))).painter as dynamic;
    expect(painter().rows[0].row.pieces, [2.5]);
    expect(painter().g.depths[0], closeTo(2.853, 1e-8));
    expect(painter().g.depths[1], closeTo(3.5985, 1e-8));
    final scroll = find.byKey(const ValueKey('box-expanded-view-mode'));
    expect(scroll.hitTestable(), findsOneWidget);
    final scrollPosition = t.getTopLeft(scroll);
    await tap('box-expanded-rows');
    expect(t.widget<Text>(find.text('+ Add row (copy selected)')).style!.fontSize, 18);
    expect(find.byKey(const ValueKey('box-row-switch')), findsNothing);
    expect(find.byKey(const ValueKey('box-row-remove')), findsNothing);
    final cancel = find.byKey(const ValueKey('box-expanded-menu-cancel'));
    expect(cancel.hitTestable(), findsOneWidget);
    expect(find.ancestor(of: cancel, matching: find.byType(SingleChildScrollView)), findsNothing);
    await tap('box-expanded-menu-cancel');
    await t.ensureVisible(find.byKey(const ValueKey('box-expanded-reference')));
    await t.pump();
    expect(scroll.hitTestable(), findsOneWidget);
    expect(t.getTopLeft(scroll), scrollPosition);
    for (final pair in [
      ('box-expanded-width', 'box-expanded-depth'),
      ('box-expanded-rows', 'box-expanded-view-mode'),
    ]) {
      final before = t.getRect(find.byKey(ValueKey(pair.$1)));
      final after = t.getRect(find.byKey(ValueKey(pair.$2)));
      expect(after.top - before.bottom, closeTo(5, .01));
    }
    await tap('box-struts-visibility');
    expect(find.text('Strut View'), findsOneWidget);
    expect(find.text('Box View'), findsOneWidget);
    await tap('box-strut-menu-setup');
    expect(find.byKey(const ValueKey('box-expanded-strut-count')), findsOneWidget);
    await tap('box-expanded-strut-plus');
    await tap('box-expanded-strut-done');
    expect(painter().rows[0].row.pieces, [2.5, 2.5]);
    expect(painter().g.depths[0], closeTo(5.353, 1e-8));
    await tap('box-expanded-close');
    expect(t.widget<Text>(find.byKey(const ValueKey('box-back-depth-0'))).data,
        '5 3/8"');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('completed depth and memory recall carry the selected strut',
      (t) async {
    t.view.physicalSize = const Size(430, 932);
    t.view.devicePixelRatio = 1;
    t.view.padding = const FakeViewPadding(bottom: 34);
    t.view.viewPadding = const FakeViewPadding(bottom: 34);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPadding);
    addTearDown(t.view.resetViewPadding);
    await t.pumpWidget(MaterialApp(
        home: BoxLayoutModeScreen(prePopulatedConduits: [
      ConduitData(size: '0.5', conduitType: BoxLayoutConduitType.emt)
    ], preCalculatedCenterToCenter: 2)));
    await t.pump();
    await t.tap(find.text('8'));
    await t.pump();
    await t.tap(find.text('✓'));
    await t.pump();
    expect(t.widget<Text>(find.byKey(const ValueKey('box-back-depth-0'))).data,
        '3/8"');
    final previewStrut = find.byKey(const ValueKey('box-preview-strut'));
    expect(previewStrut, findsNothing);
    await t.tap(find.byKey(const ValueKey('box-strut-button')));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(
        t.getRect(find.byKey(const ValueKey('box-strut-sheet-frame'))).bottom,
        lessThanOrEqualTo(932 - 34));
    await t.tap(find.byKey(const ValueKey('box-strut-depth-1.625')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('box-strut-plus')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('box-strut-done')));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(previewStrut, findsOneWidget);
    final section = t.getRect(find
        .ancestor(of: previewStrut, matching: find.byType(Stack))
        .first);
    final band = t.getRect(previewStrut);
    expect(band.bottom, closeTo(section.bottom, .01));
    expect(band.height, closeTo((section.height - 29) * 1.625 / 4, .01));
    final depthLabel = find.byKey(const ValueKey('box-back-depth-0'));
    expect(t.getCenter(depthLabel).dy, closeTo(band.center.dy, .01));
    expect(t.widget<Text>(depthLabel).style?.color, Colors.black);
    expect(t.widget<Text>(find.byKey(const ValueKey('box-back-depth-0'))).data,
        '2"');
    await t.tap(find.text('#'));
    await t.pump();
    await t.tap(find.text('MR'));
    await t.pump();
    expect(t.widget<Text>(find.byKey(const ValueKey('box-back-depth-0'))).data,
        '2"');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
  test('box-back centers include actual OD radius and stacked projection', () {
    expect(const BoxLayoutStrut().centerFromBoxBack(.706), closeTo(.353, 1e-9));
    expect(const BoxLayoutStrut(count: 1).centerFromBoxBack(.706),
        closeTo(1.228, 1e-9));
    expect(const BoxLayoutStrut(depthIn: 1.625, count: 2).projectionIn, 3.25);
    expect(
        const BoxLayoutStrut(depthIn: 1.625, count: 2).centerFromBoxBack(2.197),
        closeTo(4.3485, 1e-9));
    expect(() => const BoxLayoutStrut(count: -1).projectionIn,
        throwsArgumentError);
    expect(() => const BoxLayoutStrut(depthIn: double.nan).projectionIn,
        throwsArgumentError);
    expect(
        () => const BoxLayoutStrut().centerFromBoxBack(0), throwsArgumentError);
  });
  testWidgets('expanded spacing, exact centers and Undo survive persistent MR',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    Future<void> tap(String key) async {
      if (RegExp(r'^box-row-\d+$').hasMatch(key) &&
          find.byKey(ValueKey(key)).evaluate().isEmpty) {
        await tap('box-row-switch');
      }
      if (key == 'box-expanded-spacing-mode') {
        final control = find.byKey(ValueKey(key));
        await t.ensureVisible(control);
        await t.tap(control);
        await t.pump(const Duration(milliseconds: 400));
        final centersNotSelected =
            find.text('Show center-to-center').evaluate().isNotEmpty;
        await tap(
            centersNotSelected ? 'box-spacing-centers' : 'box-spacing-left');
        return;
      }
      if (key == 'box-expanded-settings') {
        await tap('box-expanded-rows');
        return;
      }
      if (key == 'box-row-start') key = 'box-expanded-row-start';
      if ([
            'box-expanded-strut',
            'box-expanded-row-start',
            'box-expanded-focus',
            'box-wall-offset'
          ].contains(key) &&
          find.byKey(ValueKey(key)).evaluate().isEmpty) {
        await tap('box-expanded-rows');
      }
      if (key == 'box-expanded-gap') {
        final spacing = find.byKey(const ValueKey('box-expanded-spacing-mode'));
        await t.ensureVisible(spacing);
        await t.longPress(spacing);
        await t.pump(const Duration(milliseconds: 400));
        return;
      }
      final f = find.byKey(ValueKey(key));
      await t.ensureVisible(f);
      await t.pump();
      await t.tap(f);
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
    }

    dynamic painter() => t
        .widget<CustomPaint>(find.descendant(
            of: find.byKey(const ValueKey('box-expanded-drawing')),
            matching: find.byType(CustomPaint)))
        .painter as dynamic;
    Future<void> select(int i) async {
      final box = t.renderObject<RenderBox>(
          find.byKey(const ValueKey('box-expanded-drawing')));
      await t.tapAt(box.localToGlobal(painter().g.center(i) as Offset));
      await t.pump();
    }

    await t.pumpWidget(MaterialApp(
        theme: ThemeData.dark(),
        home: BoxLayoutModeScreen(prePopulatedConduits: [
          ConduitData(size: '0.5', conduitType: BoxLayoutConduitType.emt),
          ConduitData(size: '1', conduitType: BoxLayoutConduitType.emt)
        ], preCalculatedCenterToCenter: 3)));
    await t.pump();
    await t.tap(find.text('1').first);
    await t.pump();
    await t.tap(find.text('6').first);
    await t.pump();
    await t.tap(find.text('\u2713'));
    await t.pump();
    // The initial second control opens Offset directly, without a support-mode detour.
    await tap('box-strut-button');
    await tap('box-support-offset');
    await tap('box-offset-height');
    await enterBoxInches(t, 2.5);
    await tap('box-strut-done');
    await tap('box-strut-button');
    await tap('box-support-strut');
    await tap('box-strut-depth-1.625');
    await tap('box-strut-plus');
    await tap('box-strut-depth-0.875');
    await tap('box-strut-plus');
    await tap('box-support-offset');
    await tap('box-strut-done');
    await tap('box-expand-layout');
    expect(painter().rows[0].row.useOffset, isTrue);
    expect(painter().rows[0].row.pieces, [1.625, .875]);
    final before = List<double>.from(painter().rows[0].centers);
    await tap('box-expanded-spacing-mode');
    expect(
        painter().rows[0].centers, before); // display switch is non-destructive
    await tap('box-expanded-gap');
    await enterBoxInches(t, 4);
    expect(painter().rows[0].centers[1] - painter().rows[0].centers[0],
        closeTo(4 + (.706 + 1.163) / 2, 1e-6));
    await tap('box-expanded-spacing-mode'); // clear gap instead
    await tap('box-expanded-gap');
    await enterBoxInches(t, 1.5);
    expect(painter().rows[0].centers[1] - painter().rows[0].centers[0],
        closeTo(1.5 + (.706 + 1.163) / 2, 1e-6));
    await tap('box-expanded-undo');
    expect(painter().rows[0].row.space, '4');
    // Resizing a normally spaced row preserves clear gap, including 4 -> 2.
    final originalPipeSizes = List<String>.from(painter().rows[0].row.pipes);
    await select(0);
    await tap('box-expanded-size-4');
    await tap('box-expanded-size-2');
    final resized = painter().rows[0];
    expect(
        resized.centers[1] -
            resized.centers[0] -
            (resized.ods[0] + resized.ods[1]) / 2,
        closeTo(4, 1e-6));
    await tap('box-expanded-undo');
    await tap('box-expanded-undo');
    expect(painter().rows[0].row.pipes, originalPipeSizes);
    await tap('box-expanded-rows');
    await tap('box-row-add');
    await tap('box-inch-done');
    await select(2);
    final row1 = List<double>.from(painter().rows[0].centers),
        row2 = List<double>.from(painter().rows[1].centers);
    await tap('box-expanded-center');
    await enterBoxInches(t, 5.5);
    expect(painter().rows[1].centers[0], 5.5);
    expect(painter().rows[0].centers, row1);
    expect(painter().rows[1].row.centerPitch, isNull);
    await tap('box-expanded-undo');
    expect(painter().rows[1].centers, row2);
    await select(2);
    await tap('box-expanded-center');
    await enterBoxInches(t, 5.5);
    final customMarks = List<double>.from(painter().rows[1].centers);
    final spacingButton =
        find.byKey(const ValueKey('box-expanded-spacing-mode'));
    await t.ensureVisible(spacingButton);
    await t.tap(spacingButton);
    await t.pump(const Duration(milliseconds: 400));
    await tap('box-spacing-edit-gap');
    await enterBoxInches(t, 2);
    final respaced = painter().rows[1];
    expect(respaced.row.customCenters, isFalse);
    expect(
        respaced.centers[1] -
            respaced.centers[0] -
            (respaced.ods[0] + respaced.ods[1]) / 2,
        closeTo(2, 1e-6));
    expect(painter().rows[0].centers, row1);
    await tap('box-expanded-undo');
    expect(painter().rows[1].centers, customMarks);
    expect(painter().rows[1].row.customCenters, isTrue);
    final savedRows = [
      for (final row in painter().rows) List<dynamic>.from(row.row.data)
    ];
    await tap('box-expanded-close');
    await t.pump(const Duration(seconds: 1));
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString('box_layout_memory_v1');
    expect(stored, isNotNull);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    // Fresh State and a fresh SharedPreferences cache, retaining only serialized storage.
    SharedPreferences.setMockInitialValues({'box_layout_memory_v1': stored!});
    await t.pumpWidget(MaterialApp(
        theme: ThemeData.dark(), home: const BoxLayoutModeScreen()));
    await t.pump();
    await t.tap(find.text('MR'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('box-expand-layout')), findsOneWidget);
    expect(find.byKey(const ValueKey('box-main-tips-text')), findsNothing);
    await tap('box-expand-layout');
    expect([for (final row in painter().rows) row.row.data], savedRows);
    expect(painter().rows[0].row.space, '4');
    expect(painter().rows[1].row.customCenters, isTrue);
    expect(painter().rows[1].row.offsetHeight, 2.5);
    await tap('box-expanded-close');
    expect(find.text('Saved to MR 1, including all rows. Tap MR to reopen.'),
        findsOneWidget);
    await t.ensureVisible(find.text('START NEW BOX'));
    await t.tap(find.text('START NEW BOX'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    expect(
        find.text('Box saved to MR 1. Tap MR to reopen it and keep editing.'),
        findsOneWidget);
    expect(find.byKey(const ValueKey('box-expand-layout')), findsNothing);
    await t.ensureVisible(find.text('MR'));
    await t.tap(find.text('MR'));
    await t.pump(const Duration(milliseconds: 500));
    await tap('box-expand-layout');
    expect([for (final row in painter().rows) row.row.data], savedRows);
    expect(find.byKey(const ValueKey('box-expanded-center')), findsNothing);
    expect(painter().selected, 2);
    expect(
        find.byKey(const ValueKey('box-expanded-tips-toggle')), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'fitting screening can warn above the one-inch pipe-gap preference',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(
        theme: ThemeData.dark(),
        home: BoxLayoutModeScreen(prePopulatedConduits: [
          ConduitData(size: '4', conduitType: BoxLayoutConduitType.grc),
          ConduitData(size: '4', conduitType: BoxLayoutConduitType.grc)
        ], preCalculatedCenterToCenter: 5.5)));
    await t.pump();
    for (final digit in ['2', '4']) {
      await t.tap(find.text(digit).first);
      await t.pump();
    }
    await t.tap(find.text('\u2713'));
    await t.pump();
    Future<void> tap(String key) async {
      if (RegExp(r'^box-row-\d+$').hasMatch(key) &&
          find.byKey(ValueKey(key)).evaluate().isEmpty) {
        await tap('box-row-switch');
      }
      if (key == 'box-expanded-spacing-mode') {
        final control = find.byKey(ValueKey(key));
        await t.ensureVisible(control);
        await t.tap(control);
        await t.pump(const Duration(milliseconds: 400));
        final centersNotSelected =
            find.text('Show center-to-center').evaluate().isNotEmpty;
        await tap(
            centersNotSelected ? 'box-spacing-centers' : 'box-spacing-left');
        return;
      }
      if (key == 'box-expanded-settings') {
        await tap('box-expanded-rows');
        return;
      }
      if (key == 'box-row-start') key = 'box-expanded-row-start';
      if ([
            'box-expanded-strut',
            'box-expanded-row-start',
            'box-expanded-focus',
            'box-wall-offset'
          ].contains(key) &&
          find.byKey(ValueKey(key)).evaluate().isEmpty) {
        await tap('box-expanded-rows');
      }
      if (key == 'box-expanded-gap') {
        final spacing = find.byKey(const ValueKey('box-expanded-spacing-mode'));
        await t.ensureVisible(spacing);
        await t.longPress(spacing);
        await t.pump(const Duration(milliseconds: 400));
        return;
      }
      final f = find.byKey(ValueKey(key));
      await t.ensureVisible(f);
      await t.pump();
      await t.tap(f);
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
    }

    await tap('box-expand-layout');
    expect(t.widget<Text>(find.byKey(const ValueKey('box-expanded-hint'))).data,
        contains('Myers reference'));
    await tap('box-increase-fitting-spacing');
    dynamic fittingPainter() => t
        .widget<CustomPaint>(find.descendant(
            of: find.byKey(const ValueKey('box-expanded-drawing')),
            matching: find.byType(CustomPaint)))
        .painter as dynamic;
    expect(
        fittingPainter().rows[0].centers[1] -
            fittingPainter().rows[0].centers[0],
        5.75);
    expect(fittingPainter().rows[0].row.space, '1 1/4');
    expect(find.byKey(const ValueKey('box-increase-fitting-spacing')),
        findsNothing);
    await tap('box-expanded-undo');
    expect(find.byKey(const ValueKey('box-increase-fitting-spacing')),
        findsOneWidget);
    await tap('box-expanded-gap');
    await enterBoxInches(t, 4);
    expect(find.byKey(const ValueKey('box-expanded-hint')), findsNothing);
    await tap('box-expanded-undo');
    expect(t.widget<Text>(find.byKey(const ValueKey('box-expanded-hint'))).data,
        contains('Myers reference'));
    await tap('box-increase-fitting-spacing');
    final fixedRow = List<dynamic>.from(fittingPainter().rows[0].row.data);
    await tap('box-expanded-rows');
    await tap('box-row-add');
    await enterBoxInches(t, 5.5);
    expect(find.byKey(const ValueKey('box-increase-fitting-spacing')),
        findsOneWidget);
    final fixedCenters = List<double>.from(fittingPainter().rows[1].centers);
    await tap('box-increase-fitting-spacing');
    expect(fittingPainter().rows[1].row.startIn, 5.75);
    expect(fittingPainter().rows[1].centers, fixedCenters);
    expect(fittingPainter().rows[0].row.data, fixedRow);
    expect(find.byKey(const ValueKey('box-increase-fitting-spacing')),
        findsNothing);
    await tap('box-expanded-undo');
    expect(fittingPainter().rows[1].row.startIn, 5.5);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('suggested clear gap offers a one-tap correction and Undo',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(
        theme: ThemeData.dark(),
        home: BoxLayoutModeScreen(prePopulatedConduits: [
          for (var i = 0; i < 2; i++)
            ConduitData(size: '1', conduitType: BoxLayoutConduitType.emt)
        ], preCalculatedCenterToCenter: 1.5)));
    await t.pump();
    for (final digit in ['1', '6']) {
      await t.tap(find.text(digit).first);
      await t.pump();
    }
    await t.tap(find.text('\u2713'));
    await t.pump();
    Future<void> tapKey(String key) async {
      final f = find.byKey(ValueKey(key));
      await t.ensureVisible(f);
      await t.tap(f);
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
    }

    dynamic painter() => t
        .widget<CustomPaint>(find.descendant(
            of: find.byKey(const ValueKey('box-expanded-drawing')),
            matching: find.byType(CustomPaint)))
        .painter as dynamic;
    await tapKey('box-expand-layout');
    expect(t.widget<Text>(find.byKey(const ValueKey('box-expanded-hint'))).data,
        contains('suggested 1'));
    expect(find.byKey(const ValueKey('box-increase-fitting-spacing')),
        findsNothing);
    final before = List<double>.from(painter().rows[0].centers);
    await tapKey('box-increase-clear-gap');
    final row = painter().rows[0];
    expect(row.centers[1] - row.centers[0] - (row.ods[0] + row.ods[1]) / 2,
        closeTo(1, 1e-8));
    expect(find.byKey(const ValueKey('box-increase-clear-gap')), findsNothing);
    await tapKey('box-expanded-undo');
    expect(painter().rows[0].centers, before);
    expect(
        find.byKey(const ValueKey('box-increase-clear-gap')), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'width fit opens cleanly, strut taps select rows and horizontal pans stay steady',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.runAsync(() async {
      await (FontLoader('BoxRowPreview')
            ..addFont(Future.value(ByteData.sublistView(
                await File('C:/Windows/Fonts/segoeui.ttf').readAsBytes()))))
          .load();
      await (FontLoader('MaterialIcons')
            ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
          .load();
    });
    final capture = GlobalKey();
    await t.pumpWidget(MaterialApp(
        theme: ThemeData.dark().copyWith(
            textTheme:
                ThemeData.dark().textTheme.apply(fontFamily: 'BoxRowPreview')),
        builder: (context, child) =>
            RepaintBoundary(key: capture, child: child!),
        home: BoxLayoutModeScreen(prePopulatedConduits: [
          for (final size in ['1', '2'])
            ConduitData(size: size, conduitType: BoxLayoutConduitType.emt)
        ], preCalculatedCenterToCenter: 5)));
    await t.pump();
    for (final digit in ['2', '4']) {
      await t.tap(find.text(digit).first);
      await t.pump();
    }
    await t.tap(find.text('\u2713'));
    await t.pump();
    Future<void> tap(String key) async {
      if (RegExp(r'^box-row-\d+$').hasMatch(key) &&
          find.byKey(ValueKey(key)).evaluate().isEmpty) {
        await tap('box-row-switch');
      }
      if (key == 'box-expanded-spacing-mode') {
        final control = find.byKey(ValueKey(key));
        await t.ensureVisible(control);
        await t.tap(control);
        await t.pump(const Duration(milliseconds: 400));
        final centersNotSelected =
            find.text('Show center-to-center').evaluate().isNotEmpty;
        await tap(
            centersNotSelected ? 'box-spacing-centers' : 'box-spacing-left');
        return;
      }
      if (key == 'box-expanded-settings') {
        await tap('box-expanded-rows');
        return;
      }
      if (key == 'box-row-start') key = 'box-expanded-row-start';
      if ([
            'box-expanded-strut',
            'box-expanded-row-start',
            'box-expanded-focus',
            'box-wall-offset'
          ].contains(key) &&
          find.byKey(ValueKey(key)).evaluate().isEmpty) {
        await tap('box-expanded-rows');
      }
      if (key == 'box-expanded-gap') {
        final spacing = find.byKey(const ValueKey('box-expanded-spacing-mode'));
        await t.ensureVisible(spacing);
        await t.longPress(spacing);
        await t.pump(const Duration(milliseconds: 400));
        return;
      }
      final f = find.byKey(ValueKey(key));
      await t.ensureVisible(f);
      await t.pump();
      await t.tap(f);
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
    }

    dynamic painter() => t
        .widget<CustomPaint>(find.descendant(
            of: find.byKey(const ValueKey('box-expanded-drawing')),
            matching: find.byType(CustomPaint)))
        .painter as dynamic;
    RenderBox drawing() => t.renderObject<RenderBox>(
        find.byKey(const ValueKey('box-expanded-drawing')));
    Future<void> captureImage(String name) async {
      await t.runAsync(() async {
        final image = await (capture.currentContext!.findRenderObject()
                as RenderRepaintBoundary)
            .toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('build/box_layout_qa/$name.png')
            .writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    expect(find.byKey(const ValueKey('box-main-tips-text')), findsNothing);
    await tap('box-expand-layout');
    expect(find.text('Fit width'), findsOneWidget);
    expect(painter().selected, 0);
    expect(find.byKey(const ValueKey('box-expanded-size-1')), findsNothing);

    final strutPosition =
        t.getTopLeft(find.byKey(const ValueKey('box-struts-visibility')));
    expect(strutPosition.dy, lessThan(
        t.getTopLeft(find.byKey(const ValueKey('box-expanded-width'))).dy));
    expect(t.getTopLeft(find.byKey(const ValueKey('box-expanded-width'))).dy,
        lessThan(t.getTopLeft(find.byKey(const ValueKey('box-expanded-depth'))).dy));
    expect(t.getTopLeft(find.byKey(const ValueKey('box-expanded-rows'))).dy,
        lessThan(t.getTopLeft(find.byKey(const ValueKey('box-expanded-view-mode'))).dy));
    await resetExpandedView(t, fit: true);
    await resetExpandedView(t, fit: false);
    await resetExpandedView(t, fit: true);
    await t.ensureVisible(find.byKey(const ValueKey('box-expanded-undo')));
    await t.pump();
    expect(t.getTopLeft(find.byKey(const ValueKey('box-struts-visibility'))),
        strutPosition);
    expect(find.byKey(const ValueKey('box-struts-visibility')).hitTestable(),
        findsOneWidget);
    expect(find.byKey(const ValueKey('box-expanded-gap')), findsNothing);
    expect(find.byKey(const ValueKey('box-expanded-distances')), findsNothing);
    expect(find.byKey(const ValueKey('box-expanded-settings')), findsNothing);
    expect(find.byKey(const ValueKey('box-expanded-strut')), findsNothing);
    expect(find.byKey(const ValueKey('box-expanded-undo')).hitTestable(),
        findsOneWidget);
    final undo = find.byKey(const ValueKey('box-expanded-undo'));
    expect(t.widget<OutlinedButton>(undo).onPressed, isNotNull);
    final noUndoCenters = List<double>.from(painter().g.centers as List);
    await tap('box-expanded-undo');
    expect(painter().g.centers, noUndoCenters);
    // Rotated layout: the horizontal toolbar axis is screen Y.
    expect(
        t.getTopLeft(undo).dy,
        lessThan(
            t.getTopLeft(find.byKey(const ValueKey('box-expanded-help'))).dy));
    expect(
        t.getCenter(find.byKey(const ValueKey('box-expanded-close'))).dx,
        closeTo(t.getCenter(undo).dx, .01));

    final originalScale = painter().g.scale;
    // Actual depth must be reachable without reducing horizontal scale.
    for (final deepBox in [12.0, 48.0]) {
      await tap('box-expanded-depth');
      await enterBoxInches(t, deepBox);
      expect(painter().g.box.top, greaterThanOrEqualTo(40));
      expect(painter().g.scale, closeTo(originalScale, 1e-9));
      final viewer = t.renderObject<RenderBox>(find.byType(InteractiveViewer));
      Offset top() => viewer.globalToLocal(drawing().localToGlobal(
          Offset(painter().g.box.center.dx, painter().g.box.top)));
      final from = viewer.localToGlobal(Offset(20, viewer.size.height * .2));
      final to = viewer.localToGlobal(Offset(20, viewer.size.height * .8));
      for (var attempt = 0; attempt < 30 && top().dy < 0; attempt++) {
        await t.dragFrom(from, to - from);
        await t.pump(const Duration(milliseconds: 400));
      }
      expect(top().dy, inInclusiveRange(0, viewer.size.height));
      await resetExpandedView(t, fit: true);
    }
    await tap('box-expanded-depth');
    await enterBoxInches(t, 36);
    expect(painter().g.scale, closeTo(originalScale, 1e-9));
    await tap('box-expanded-strut');
    await tap('box-expanded-strut-plus');
    await tap('box-expanded-strut-done');
    final g = painter().g;
    expect(g.scale, closeTo(originalScale, 1e-9));
    expect(painter().boxBackLabelPosition.dy, greaterThan(g.box.bottom));
    final backViewer =
        t.renderObject<RenderBox>(find.byType(InteractiveViewer));
    expect(
        backViewer
            .globalToLocal(drawing()
                .localToGlobal(painter().boxBackLabelPosition as Offset))
            .dy,
        lessThan(backViewer.size.height));
    expect(painter().guideColor(0), Colors.white);
    expect(painter().guideColor(1), Colors.greenAccent);
    expect(painter().upperGuideStart(0).dy,
        greaterThan(painter().horizontalLabelRect(0).bottom));
    final support = painter().rows[0];
    expect(painter().depthLabelPosition(0).dy,
        closeTo((g.y(support.row.startIn) + g.y(support.face)) / 2, 1e-6));

    for (var i = 0; i < g.ods.length; i++) {
      expect(painter().rulerYForRow(0),
          lessThan(g.center(i).dy - g.ods[i] * g.scale / 2 - 20));
    }
    await captureImage('width_fit_single_row');
    final before = drawing().localToGlobal(g.center(0) as Offset);
    await t.tapAt(before);
    await t.pump();
    expect(find.byKey(const ValueKey('box-expanded-size-1')), findsOneWidget);
    expect(
        (drawing().localToGlobal(painter().g.center(0) as Offset) - before)
            .distance,
        lessThan(.01));
    final beforeRemoval = List<double>.from(painter().rows[0].centers);
    await tap('box-expanded-spacing-mode');
    expect(painter().horizontalText(0), '--');
    expect(painter().horizontalText(1), '5\u2033');
    await tap('box-expanded-spacing-mode');
    expect(painter().horizontalText(1), isNot('5\u2033'));
    expect(painter().rows[0].centers, beforeRemoval);
    await tap('box-expanded-remove');
    expect(painter().rows[0].row.pipes.length, 1);
    expect(painter().rows[0].centers, [beforeRemoval[1]]);
    await tap('box-expanded-undo');
    expect(painter().rows[0].centers, beforeRemoval);
    await tap('box-expanded-depth');
    await enterBoxInches(t, 0); // A normal AUTO row locks vertical motion.
    await tap('box-expanded-width');
    await enterBoxInches(t, 96);
    await resetExpandedView(t, fit: false);
    expect(t.widget<InteractiveViewer>(find.byType(InteractiveViewer)).panAxis,
        PanAxis.horizontal);
    final controller = t
        .widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .transformationController!;
    final workViewer =
        t.renderObject<RenderBox>(find.byType(InteractiveViewer));
    final firstWork = workViewer.globalToLocal(
        drawing().localToGlobal(painter().g.center(0) as Offset));
    expect(firstWork.dx, greaterThan(0));
    expect(firstWork.dx, lessThan(workViewer.size.width));

    await t.drag(find.byType(InteractiveViewer), const Offset(-65, 35));
    await t.pump();
    await t.pump(const Duration(milliseconds: 800));
    expect(controller.value.entry(0, 3), lessThan(0));
    expect(controller.value.entry(1, 3), closeTo(0, .01));
    await resetExpandedView(t, fit: true);
    expect(controller.value.getMaxScaleOnAxis(), 1);
    expect(controller.value.entry(0, 3), 0);
    await tap('box-expanded-width');
    await enterBoxInches(t, 24);
    await tap('box-expanded-rows');
    await tap('box-row-add');
    final scaleBeforeRow = painter().g.scale;
    await enterBoxInches(t, 7);
    expect(painter().activeRow, 1);
    expect(painter().g.scale, closeTo(scaleBeforeRow, 1e-6));
    expect(t.widget<InteractiveViewer>(find.byType(InteractiveViewer)).panAxis,
        PanAxis.vertical);

    expect(
        painter()
            .measurementLabelIndices
            .every((i) => painter().rowIndices[i] == painter().activeRow),
        isTrue);

    final unchangedRows = [
      for (final row in painter().rows) List<double>.from(row.centers)
    ];
    await tap('box-expanded-spacing-mode');
    expect(painter().horizontalText(2), '--');
    expect(painter().horizontalText(3),
        '${painter().format(unchangedRows[1][1] - unchangedRows[1][0])}\u2033');
    expect(painter().rows[0].centers, unchangedRows[0]);
    expect(painter().rows[1].centers, unchangedRows[1]);
    await tap('box-expanded-spacing-mode');
    // Whole-row drag updates support/pipe depth live, preserving all X centers.
    final rowDragBefore = [
      for (final row in painter().rows) List<dynamic>.from(row.row.data)
    ];
    final activeSupport = painter().rows[1];
    final dragStart = Offset(painter().g.box.left + 12,
        painter().g.y((activeSupport.face + activeSupport.row.startIn) / 2));
    final gesture = await t.startGesture(drawing().localToGlobal(dragStart));
    await t.pump(const Duration(milliseconds: 600));
    await gesture.moveTo(drawing()
        .localToGlobal(dragStart - Offset(0, painter().g.scale * 1.25)));
    await t.pump();
    expect(painter().rows[1].row.startIn, closeTo(8.25, 1 / 32));
    expect(painter().rows[0].row.data, rowDragBefore[0]);
    expect(painter().rows[0].centers, unchangedRows[0]);
    expect(painter().rows[1].centers, unchangedRows[1]);
    await gesture.up();
    await t.pump(const Duration(milliseconds: 400));
    await tap('box-expanded-undo');
    expect([for (final row in painter().rows) row.row.data], rowDragBefore);
    final beforeHidingRows = [
      for (final row in painter().rows) List<dynamic>.from(row.row.data)
    ];
    final beforeHidingDepths = List<double>.from(painter().g.depths as List);
    await tap('box-struts-visibility');
    await tap('box-box-view');
    expect(painter().showStruts, isFalse);
    expect(painter().strutDimension, isNull);
    expect([for (final row in painter().rows) row.row.data], beforeHidingRows);
    expect(painter().g.depths, beforeHidingDepths);
    await captureImage('struts_hidden_blue_box');
    await tap('box-struts-visibility');
    await tap('box-strut-view');
    expect(painter().showStruts, isTrue);
    final strut = painter().strutDimension
        as ({Offset start, Offset end, String label});
    final supportForDimension = painter().rows[painter().activeRow];
    final geometry = painter().g;
    expect(strut.start, Offset(geometry.box.right + 28,
        geometry.y(supportForDimension.row.startIn)));
    expect(strut.end,
        Offset(geometry.box.right + 28, geometry.y(supportForDimension.face)));
    expect(strut.label,
        '${painter().format(supportForDimension.face - supportForDimension.row.startIn)}″');
    expect(painter().rowStartText(1), contains('Row 2 start   7'));
    expect(painter().rowStartLabelRect(1).deflate(6.0).left,
        greaterThan(painter().g.box.right));
    final oldRow0 = List<dynamic>.from(painter().rows[0].row.data);
    final oldCenters = [
      for (final row in painter().rows) List<double>.from(row.centers)
    ];
    await t.tapAt(drawing().localToGlobal(painter().g.center(2) as Offset));
    await t.pump();
    await tap('box-expanded-remove');
    expect(painter().rows[1].row.pipes.length, 1);
    expect(painter().rows[0].row.data, oldRow0);
    expect(painter().rows[1].centers, [oldCenters[1][1]]);
    await tap('box-expanded-undo');
    expect(painter().rows[1].centers, oldCenters[1]);
    final oldDepth = painter().g.depths[2] as double;
    await captureImage('row_start_editable');
    await t.tapAt(
        drawing().localToGlobal(painter().rowStartLabelPosition(1) as Offset));
    await t.pump();
    expect(find.text('Row 2 start from box back'), findsOneWidget);
    await enterBoxInches(t, 9.5);
    expect(painter().rows[1].row.startIn, 9.5);
    expect(painter().rows[0].row.data, oldRow0);
    expect([for (final row in painter().rows) row.centers], oldCenters);
    expect(painter().g.depths[2], closeTo(oldDepth + 2.5, 1e-6));
    await tap('box-expanded-undo');
    expect(painter().rows[1].row.startIn, 7);
    await tap('box-expanded-row-start');
    await enterBoxInches(t, 8);
    expect(painter().rows[1].row.startIn, 8);
    await tap('box-expanded-undo');
    expect(painter().rows[1].row.startIn, 7);
    final overviewViewer =
        t.renderObject<RenderBox>(find.byType(InteractiveViewer));
    for (var i = 0; i < painter().g.ods.length; i++) {
      if (painter().rowIndices[i] != painter().activeRow) continue;
      final point = overviewViewer.globalToLocal(
          drawing().localToGlobal(painter().g.center(i) as Offset));
      final radius = painter().g.ods[i] * painter().g.scale / 2;
      expect(point.dy - radius, greaterThanOrEqualTo(0));
      expect(point.dy + radius, lessThanOrEqualTo(overviewViewer.size.height));
    }
    final viewer = t.renderObject<RenderBox>(find.byType(InteractiveViewer));
    controller.value = Matrix4.translationValues(
        0, viewer.size.height - drawing().size.height, 0);
    await t.pump();
    final row = painter().rows[0];
    await t.tapAt(drawing().localToGlobal(Offset(
        painter().g.box.left + 12, painter().g.y(row.row.startIn + .4))));
    await t.pump();
    expect(painter().activeRow, 0);
    expect(painter().selected, 0);
    expect(find.byKey(const ValueKey('box-expanded-size-1')), findsNothing);
    await captureImage('width_fit_active_strut');
    final zoomScale = painter().g.scale;
    controller.value = Matrix4.diagonal3Values(1.5, 1.5, 1);
    t
        .widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .onInteractionUpdate!(ScaleUpdateDetails(scale: 1.5));
    await t.pump();
    expect(t.widget<InteractiveViewer>(find.byType(InteractiveViewer)).panAxis,
        PanAxis.aligned);
    expect(painter().g.scale,
        zoomScale); // pinch changes viewport, never physical layout
    await resetExpandedView(t, fit: true);
    expect(t.widget<InteractiveViewer>(find.byType(InteractiveViewer)).panAxis,
        PanAxis.vertical);

    t.view.physicalSize = const Size(320, 568);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    for (final key in [
      'box-expanded-undo',
      'box-expanded-help',
      'box-expanded-close'
    ]) {
      final control = find.byKey(ValueKey(key));
      expect(control.hitTestable(), findsOneWidget);
      expect(t.getBottomRight(control).dy, lessThanOrEqualTo(568 - 12));
      expect(t.getTopLeft(control).dy, greaterThanOrEqualTo(0));
    }
    await captureImage('small_phone_toolbar_clearance');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'strut selection does not add and minus removes only highlighted size',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(const MaterialApp(home: BoxLayoutModeScreen()));
    await t.pump();
    Future<void> tap(String key) async {
      if (RegExp(r'^box-row-\d+$').hasMatch(key) &&
          find.byKey(ValueKey(key)).evaluate().isEmpty) {
        await tap('box-row-switch');
      }
      if (key == 'box-expanded-spacing-mode') {
        final control = find.byKey(ValueKey(key));
        await t.ensureVisible(control);
        await t.tap(control);
        await t.pump(const Duration(milliseconds: 400));
        final centersNotSelected =
            find.text('Show center-to-center').evaluate().isNotEmpty;
        await tap(
            centersNotSelected ? 'box-spacing-centers' : 'box-spacing-left');
        return;
      }
      if (key == 'box-expanded-settings') {
        await tap('box-expanded-rows');
        return;
      }
      if (key == 'box-row-start') key = 'box-expanded-row-start';
      if ([
            'box-expanded-strut',
            'box-expanded-row-start',
            'box-expanded-focus',
            'box-wall-offset'
          ].contains(key) &&
          find.byKey(ValueKey(key)).evaluate().isEmpty) {
        await tap('box-expanded-rows');
      }
      if (key == 'box-expanded-gap') {
        final spacing = find.byKey(const ValueKey('box-expanded-spacing-mode'));
        await t.ensureVisible(spacing);
        await t.longPress(spacing);
        await t.pump(const Duration(milliseconds: 400));
        return;
      }
      await t.tap(find.byKey(ValueKey(key)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
    }

    String count() =>
        t.widget<Text>(find.byKey(const ValueKey('box-strut-count'))).data!;
    await tap('box-strut-button');
    await tap('box-strut-depth-1.625');
    expect(count(), '0');
    expect(find.text('No strut \u00b7 0\u2033 projection'), findsOneWidget);
    await tap('box-strut-plus');
    await tap('box-strut-plus');
    expect(count(), '2');
    expect(find.text('Total projection: 3 1/4\u2033'), findsOneWidget);
    await tap('box-strut-depth-0.875');
    expect(count(), '0');
    expect(find.text('Total projection: 3 1/4\u2033'), findsOneWidget);
    expect(
        t
            .widget<OutlinedButton>(
                find.byKey(const ValueKey('box-strut-minus')))
            .onPressed,
        isNull);
    await tap('box-strut-plus');
    expect(count(), '1');
    expect(find.text('Total projection: 4 1/8\u2033'), findsOneWidget);
    await tap('box-strut-depth-1.625');
    await tap('box-strut-minus');
    expect(count(), '1');
    expect(find.text('Total projection: 2 1/2\u2033'), findsOneWidget);
    await tap('box-strut-depth-0.875');
    await tap('box-strut-minus');
    expect(count(), '0');
    expect(find.text('Total projection: 1 5/8\u2033'), findsOneWidget);
    expect(
        t
            .widget<OutlinedButton>(
                find.byKey(const ValueKey('box-strut-minus')))
            .onPressed,
        isNull);
    await tap('box-strut-done');
    await tap('box-strut-button');
    expect(count(), '0'); // selected size retained; deep piece still present
    await tap('box-strut-depth-1.625');
    expect(count(), '1');
    await tap('box-strut-minus');
    expect(find.text('No strut \u00b7 0\u2033 projection'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });
}

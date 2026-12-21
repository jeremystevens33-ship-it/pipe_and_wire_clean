import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/power_equations_solver.dart';
import 'package:pipe_and_wire_clean/reference_hub.dart';

void main() {
  testWidgets('Reference Hub highlights whole rows and fits both color panels', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPadding);
    await t.runAsync(() async {
      final font = File('C:/Windows/Fonts/segoeui.ttf');
      if (font.existsSync()) {
        await (FontLoader('ReferenceFit')..addFont(Future.value(
          ByteData.sublistView(await font.readAsBytes())))).load();
      }
    });
    await t.pumpWidget(MaterialApp(
      theme: ThemeData.dark().copyWith(textTheme:
        ThemeData.dark().textTheme.apply(fontFamily: 'ReferenceFit')),
      home: const ReferenceHub(),
    ));
    await t.pump();
    Finder row(String category, String id) => find.byKey(ValueKey('reference-row-$category-$id'));
    bool? selected(Finder target) => t.widget<Semantics>(
      find.ancestor(of: target, matching: find.byType(Semantics)).first).properties.selected;
    final angle = row('Bending', '15°');
    await t.tap(angle);
    await t.pump();
    expect(selected(angle), isTrue);
    await t.tap(row('Bending', '30°'));
    await t.pump();
    expect(selected(angle), isFalse);
    expect(selected(row('Bending', '30°')), isTrue);
    final frame = find.byKey(const ValueKey('reference-frame'));
    final commonFrameHeight = t.getSize(frame).height;
    expect(t.getBottomRight(row('Bending', '60°')).dy,
      lessThan(t.getBottomRight(frame).dy));
    expect(t.getBottomRight(frame).dy - t.getBottomRight(find.text('Swipe chart for all angles')).dy,
      lessThan(30));
    final bendingPager = find.descendant(of: frame, matching: find.byType(PageView));
    for (var page = 0; page < 3; page++) {
      await t.fling(bendingPager, const Offset(-280, 0), 1000);
      await t.pump();
      await t.pump(const Duration(seconds: 1));
    }
    final angle77 = row('Bending', '77°');
    await t.scrollUntilVisible(angle77, 180, scrollable: find.descendant(
      of: frame, matching: find.byType(Scrollable)).last);
    await t.tap(angle77);
    await t.pump();
    expect(selected(angle77), isTrue);
    expect(t.getSize(frame).height, greaterThan(commonFrameHeight));
    await t.tap(find.text('Color Codes'));
    await t.pump();
    expect(find.descendant(of: frame, matching: find.byType(Scrollable)), findsNothing);
    expect(t.getBottomRight(find.text('41, 42').last).dy, lessThan(t.getBottomRight(frame).dy));
    final phaseA = t.getCenter(find.text('PHASE A').first).dx;
    final phaseC = t.getCenter(find.text('PHASE C').first).dx;
    expect((phaseA + phaseC) / 2, closeTo(t.getCenter(frame).dx, 1));
    expect(t.getCenter(find.text('PHASE B').first).dx, closeTo(t.getCenter(frame).dx, 1));
    await t.tap(find.text('Pipe O.D.'));
    await t.pump();
    final pipe = row('Pipe O.D.', '2 1/2"');
    await t.scrollUntilVisible(pipe, 100, scrollable: find.descendant(
      of: frame, matching: find.byType(Scrollable)).last);
    await t.tap(pipe);
    await t.pump();
    expect(selected(pipe), isTrue);
    t.view.physicalSize = const Size(432, 960);
    await t.pump();
    final lastPipe = row('Pipe O.D.', '4"');
    expect(t.getBottomRight(lastPipe).dy, lessThan(t.getBottomRight(frame).dy));
    expect(t.getBottomRight(frame).dy - t.getBottomRight(find.text('Swipe for PVC & IMC')).dy,
      lessThan(30));
    await t.tap(find.text('Breakers/Ground'));
    await t.pump();
    final breaker = row('Breakers/Ground', '25A');
    await t.ensureVisible(breaker);
    await t.tap(breaker);
    await t.pump();
    expect(selected(breaker), isTrue);
    expect(find.descendant(of: breaker, matching: find.text('#10')), findsOneWidget);
    expect(find.descendant(of: breaker, matching: find.text('#8')), findsOneWidget);
    await t.tap(find.byIcon(Icons.info_outline));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Breakers/Ground Help'), findsOneWidget);
    Navigator.of(t.element(find.byType(AlertDialog))).pop();
    await t.pump(const Duration(milliseconds: 300));
    final categoryPager = find.byType(PageView).first;
    await t.fling(categoryPager, const Offset(-280, 0), 1000);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Box Fill'));
    await t.pump();
    final box = row('Box Fill', '4/O deep (2⅛″)');
    await t.scrollUntilVisible(box, 150, scrollable: find.descendant(
      of: frame, matching: find.byType(Scrollable)).last);
    expect(find.descendant(of: box, matching: find.text('21.5')), findsOneWidget);
    final five = row('Box Fill', '5S (1½″)');
    await t.scrollUntilVisible(five, 150, scrollable: find.descendant(
      of: frame, matching: find.byType(Scrollable)).last);
    expect(find.descendant(of: five, matching: find.text('29.5')), findsOneWidget);
    final wire = row('Box Fill', 'allowance-12');
    await t.scrollUntilVisible(wire, 180, scrollable: find.descendant(
      of: frame, matching: find.byType(Scrollable)).last);
    expect(find.descendant(of: wire, matching: find.text('2.25')), findsOneWidget);
    await t.tap(find.text('Support'));
    await t.pump();
    final support = row('Support', 'plastic-1¼–2″');
    await t.scrollUntilVisible(support, 180, scrollable: find.descendant(
      of: frame, matching: find.byType(Scrollable)).last);
    expect(find.descendant(of: support, matching: find.text('5 ft')), findsOneWidget);
    await t.tap(find.text('Decimals'));
    await t.pump();
    expect(t.getSize(frame).height, lessThan(600));
    expect(t.getBottomRight(find.text('1.000')).dy, lessThan(t.getBottomRight(frame).dy));
    expect(t.takeException(), isNull);
  });

  for (final spec in [
    (const Size(375, 812), 1.0),
    (const Size(393, 852), 1.0),
    (const Size(390, 844), 1.15),
  ]) {
    testWidgets('whole Ohm panel clears answer at ${spec.$1} text ${spec.$2}', (t) async {
      SharedPreferences.setMockInitialValues({'job_board_tips_hidden_v1': true});
      t.view.physicalSize = spec.$1;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.runAsync(() async {
        final font = File('C:/Windows/Fonts/segoeui.ttf');
        if (font.existsSync()) {
          await (FontLoader('OhmFit')..addFont(Future.value(
            ByteData.sublistView(await font.readAsBytes())))).load();
        }
      });
      await t.pumpWidget(MaterialApp(
        theme: ThemeData.dark().copyWith(textTheme:
          ThemeData.dark().textTheme.apply(fontFamily: 'OhmFit')),
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(
            padding: const EdgeInsets.only(top: 59, bottom: 34),
            viewPadding: const EdgeInsets.only(top: 59, bottom: 34),
            textScaler: TextScaler.linear(spec.$2)), child: child!),
        home: const PowerEquationsSolver()));
      await t.pump(const Duration(seconds: 1));
      final viewport = t.getRect(find.byKey(const ValueKey('ohms-workbench-scroll')));
      final panel = t.getRect(find.byKey(const ValueKey('ohms-console-panel')));
      expect(panel.bottom, lessThanOrEqualTo(viewport.bottom - 6));
      final controls = find.byKey(const ValueKey('ohms-controls-scroll'));
      final scrollable = find.descendant(
          of: controls, matching: find.byType(Scrollable)).first;
      for (final mode in ['dc', 'acSingle', 'acThree']) {
        await t.tap(find.byKey(ValueKey('ohms-mode-$mode')));
        await t.pump();
        expect(t.getRect(find.byKey(const ValueKey('ohms-console-panel'))), panel);
        expect(t.state<ScrollableState>(scrollable).position.maxScrollExtent,
            lessThanOrEqualTo(2), reason: 'All $mode controls should fit');
      }
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
  testWidgets(
      'iPhone reference frame and initial AC console clear pinned controls',
      (t) async {
    SharedPreferences.setMockInitialValues({'job_board_tips_hidden_v1': true});
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.runAsync(() async {
      final file = File('C:/Windows/Fonts/segoeui.ttf');
      if (file.existsSync()) {
        await (FontLoader('CompactTools')
              ..addFont(
                  Future.value(ByteData.sublistView(await file.readAsBytes()))))
            .load();
      }
    });
    Widget app(Widget screen) => MaterialApp(
        theme: ThemeData.dark().copyWith(
            textTheme:
                ThemeData.dark().textTheme.apply(fontFamily: 'CompactTools')),
        builder: (c, child) => MediaQuery(
            data: MediaQuery.of(c).copyWith(
                padding: const EdgeInsets.only(top: 47, bottom: 34),
                viewPadding: const EdgeInsets.only(top: 47, bottom: 34)),
            child: child!),
        home: screen);
    await t.pumpWidget(app(const ReferenceHub()));
    await t.pump();
    final referenceBorder = find.descendant(
        of: find.byKey(const ValueKey('reference-frame')),
        matching: find.byType(DecoratedBox)).first;
    expect(t.getBottomRight(referenceBorder).dy,
        lessThanOrEqualTo(844 - 34 - 8));
    expect(t.getTopLeft(referenceBorder).dx,
        greaterThanOrEqualTo(8));
    expect(t.takeException(), isNull);
    final capture = GlobalKey();
    await t.pumpWidget(app(
        RepaintBoundary(key: capture, child: const PowerEquationsSolver())));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    final ohmsViewport = t.getRect(find.byKey(const ValueKey('ohms-workbench-scroll')));
    final ohmsPanel = t.getRect(find.byKey(const ValueKey('ohms-console-panel')));
    expect(ohmsPanel.bottom, lessThanOrEqualTo(ohmsViewport.bottom - 6));
    await t.tap(find.text('AC Lab'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    final viewport =
        t.getRect(find.byKey(const ValueKey('ac-workbench-scroll')));
    final panel = t.getRect(find.byKey(const ValueKey('ac-console-panel')));
    expect(panel.bottom, lessThanOrEqualTo(viewport.bottom + 1));
    expect(t.getRect(find.byKey(const ValueKey('ac-result'))).top,
        greaterThanOrEqualTo(viewport.bottom));
    await t.runAsync(() async {
      final image = await (capture.currentContext!.findRenderObject()!
              as RenderRepaintBoundary)
          .toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory('build/power_preview_qa').createSync(recursive: true);
      File('build/power_preview_qa/ac_compact_iphone.png')
          .writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}

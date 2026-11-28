import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/voltage_drop_dial.dart';
import 'package:pipe_and_wire_clean/pipe_and_box_fill.dart';

void main() {
  test('extended wheel ranges preserve exact values at step transitions', () {
    expect(voltageDropLengths.take(101), List.generate(101, (i) => i * 5));
    expect(voltageDropLengths.skip(101), List.generate(20, (i) => 525 + i * 25));
    expect(voltageDropLengths.last, 1000);
    expect(voltageDropLoads.take(51), List.generate(51, (i) => i));
    expect(voltageDropLoads.skip(51), List.generate(90, (i) => 55 + i * 5));
    expect(voltageDropLoads.last, 500);
  });

  testWidgets('long-range wheels travel farther on the same flick and stay bounded', (tester) async {
    Future<int> flick(bool longRange) async {
      final controller = FixedExtentScrollController(initialItem: 50);
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: SizedBox(
        width: 160, child: VoltageDropDial(label: 'Length', unit: 'ft', controller: controller,
          longRangeFling: longRange, items: List.generate(300, (i) => '$i'), onChanged: (_) {}))))));
      await tester.fling(find.byType(ListWheelScrollView), const Offset(0, -50), 1200);
      await tester.pumpAndSettle();
      final result = controller.selectedItem;
      expect(result, inInclusiveRange(0, 299));
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
      return result;
    }
    final ordinary = await flick(false);
    final longer = await flick(true);
    expect(longer, greaterThan(ordinary));
  });

  testWidgets('compact length wheel preserves scrolling and range', (tester) async {
    final controller = FixedExtentScrollController(initialItem: 20);
    addTearDown(controller.dispose);
    var selected = 20;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: SizedBox(
      width: 130, child: VoltageDropDial(label: 'Length', unit: 'ft', controller: controller,
        items: List.generate(101, (i) => '${i * 5}'), onChanged: (i) => selected = i))))));
    expect(find.byType(IconButton), findsNothing);
    expect(tester.getSize(find.byType(VoltageDropDial)).height, lessThanOrEqualTo(112));
    await tester.drag(find.byType(ListWheelScrollView), const Offset(0, -56));
    await tester.pumpAndSettle();
    expect(selected, greaterThan(20));
    controller.jumpToItem(0);
    await tester.pump();
    expect(controller.selectedItem, 0);
    controller.jumpToItem(100);
    await tester.pump();
    expect(controller.selectedItem, 100);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('narrow wheel remains usable at larger text', (tester) async {
    final controller = FixedExtentScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.5)), child: child!),
      home: Scaffold(body: Center(child: SizedBox(width: 130, child: VoltageDropDial(
        label: 'Load', unit: 'Amps', controller: controller,
        items: const ['Auto', '1', '2'], onChanged: (_) {}))))));
    expect(tester.takeException(), isNull);
  });

  for (final profile in [(const Size(360, 640), 1.0), (const Size(432, 960), 1.0),
      (const Size(360, 640), 1.3)]) {
    testWidgets('all voltage-drop values fit without panel scrolling: $profile', (tester) async {
      tester.view.physicalSize = profile.$1;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(profile.$2)), child: child!),
        home: const PipeAndBoxFill()));
      await tester.pump(const Duration(milliseconds: 600));
      final deratingTop = tester.getRect(find.byKey(const ValueKey('derating-panel'))).top;
      await tester.tap(find.text('VOLTAGE DROP'));
      await tester.pump();
      final panel = find.byKey(const ValueKey('voltage-drop-panel'));
      expect(find.byType(VoltageDropDial), findsNWidgets(3));
      expect(find.ancestor(of: panel, matching: find.byType(SingleChildScrollView)), findsNothing);
      expect(find.byKey(const ValueKey('voltage-drop-swipe-cue')), findsOneWidget);
      final before = tester.getRect(panel);
      expect(before.top, closeTo(deratingTop - 45, 1));
      for (final label in ['Voltage', 'Length', 'Load']) {
        final dial = find.byKey(ValueKey('voltage-drop-$label-wheel'));
        final rect = tester.getRect(dial);
        expect(rect.top, greaterThanOrEqualTo(before.top));
        expect(rect.bottom, lessThanOrEqualTo(before.bottom));
        expect(dial.hitTestable(), findsOneWidget);
      }
      final length = find.byKey(const ValueKey('voltage-drop-Length-wheel'));
      await tester.drag(length, const Offset(0, -50));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      int selected(String label) => (tester.widget<ListWheelScrollView>(
        find.byKey(ValueKey('voltage-drop-$label-wheel'))).controller! as FixedExtentScrollController).selectedItem;
      expect(selected('Length'), greaterThan(0));
      expect(selected('Voltage'), 0);
      expect(selected('Load'), 0);
      expect(tester.getRect(panel), before);
      await tester.tap(find.text('DERATING'));
      await tester.pump();
      expect(tester.getRect(find.byKey(const ValueKey('derating-panel'))).top, closeTo(deratingTop, 1));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 8));
    });
  }
}

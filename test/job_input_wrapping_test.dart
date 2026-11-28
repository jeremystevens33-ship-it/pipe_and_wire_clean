import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/job_input_field.dart';

void main() {
  testWidgets('inline numeric entry keeps a white label below the app bar',
      (tester) async {
    final controller = TextEditingController();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
            appBar: AppBar(title: const Text('General load')),
            body: SingleChildScrollView(
                child: Column(children: [
              const SizedBox(height: 240),
              JobInputField(
                  controller: controller,
                  kind: JobKeypadKind.number,
                  decoration: const InputDecoration(
                      labelText: 'Calculated floor area (ft²)',
                      border: OutlineInputBorder())),
              const SizedBox(height: 300),
            ])))));
    await tester.tap(find.byTooltip('Type Calculated floor area (ft²)'));
    await tester.pumpAndSettle();
    final label = find.text('Calculated floor area (ft²)');
    expect(tester.widget<Text>(label).style!.color, Colors.white);
    expect(tester.getTopLeft(label).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(find.byType(AppBar)).dy));
    await tester.ensureVisible(find.text('Done'));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
  testWidgets('details grow while the inline keyboard edits the field',
      (tester) async {
    final controller = TextEditingController();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
      child: SizedBox(
          width: 320,
          child: JobInputField(
            controller: controller,
            textStyle: const TextStyle(fontSize: 20),
            decoration: const InputDecoration(
                labelText: 'Details / blocked reason (optional)',
                border: OutlineInputBorder()),
          )),
    ))));
    final field = find.byType(TextFormField);
    final originalHeight = tester.getSize(field).height;
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    controller.value = const TextEditingValue(
      text:
          'Pull wire from L2 to LCP and from L2 to the AC unit. Verify all circuit labels before terminating the conductors.',
      selection: TextSelection.collapsed(offset: 113),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(field).height, greaterThan(originalHeight * 2));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
}

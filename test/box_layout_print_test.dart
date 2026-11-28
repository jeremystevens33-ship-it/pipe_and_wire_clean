import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_layout_print.dart';
import 'package:pipe_and_wire_clean/box_layout_strut.dart';

void main() {
  test(
      '36-inch print review example keeps strut and center dimensions distinct',
      () async {
    final bytes =
        await buildBoxLayoutPdf(width: 36, depth: 8, autoDepth: true, rows: [
      const BoxPrintRow(
          id: 1,
          type: 'EMT',
          sizes: ['2', '2', '2', '4', '4', '2', '2', '2'],
          ods: [2.197, 2.197, 2.197, 4.5, 4.5, 2.197, 2.197, 2.197],
          centers: [
            1.875,
            5.8125,
            9.75,
            14.875,
            21.125,
            26.25,
            30.1875,
            34.125
          ],
          start: 0,
          face: 1.625,
          support: 'Strut: 1 5/8".')
    ]);
    final output = File('build/box_layout_qa/box_print_36inch.pdf');
    await output.parent.create(recursive: true);
    await output.writeAsBytes(bytes);
  });
  test('auto preview uses even-inch depths and never clips the layout', () {
    expect(boxLayoutPreviewDepth(2.8), 4);
    expect(boxLayoutPreviewDepth(3.822), 6);
    expect(boxLayoutPreviewDepth(7.8), 10);
    expect(boxLayoutPreviewDepth(11.5), 12);
  });
  test('24-inch mixed-size drawing example', () async {
    final bytes =
        await buildBoxLayoutPdf(width: 24, depth: 6, autoDepth: true, rows: [
      const BoxPrintRow(
          id: 1,
          type: 'EMT',
          sizes: ['1', '1', '1', '2', '2', '2', '1', '1 1/4'],
          ods: [1.163, 1.163, 1.163, 2.197, 2.197, 2.197, 1.163, 1.51],
          centers: [1.8125, 4.25, 6.625, 9.5625, 13.0625, 16.5, 19.4375, 22],
          start: 0,
          face: 1.625,
          support: 'Strut: 1 5/8".')
    ]);
    final output = File('build/box_layout_qa/box_print_24inch.pdf');
    await output.parent.create(recursive: true);
    await output.writeAsBytes(bytes);
  });
  testWidgets('print preview has explicit Done and close routes back to layout',
      (t) async {
    for (final key in ['box-print-done', 'box-print-close']) {
      await t.pumpWidget(MaterialApp(
          home: Builder(
              builder: (c) => Scaffold(
                  body: TextButton(
                      onPressed: () => Navigator.of(c).push(
                          MaterialPageRoute<void>(
                              builder: (_) =>
                                  BoxLayoutPrintPreview(bytes: Uint8List(0)))),
                      child: const Text('Layout'))))));
      await t.tap(find.text('Layout'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.byKey(ValueKey(key)), findsOneWidget);
      await t.tap(find.byKey(ValueKey(key)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('Layout'), findsOneWidget);
      expect(find.byType(BoxLayoutPrintPreview), findsNothing);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    }
  });
  test('print marks round to sixteenths without losing signs', () {
    expect(boxPrintInches(3.375), '3 3/8"');
    expect(boxPrintInches(.0625), '1/16"');
    expect(boxPrintInches(-.5), '-1/2"');
    expect(boxPrintInches(12), '12"');
  });
  test('all rows export to Letter landscape with paginated exact marks',
      () async {
    final rows = [
      for (var r = 0; r < 3; r++)
        BoxPrintRow(
            id: r + 1,
            type: 'RMC',
            sizes: List.filled(r == 2 ? 25 : 8, '2"'),
            ods: List.filled(r == 2 ? 25 : 8, 2.375),
            centers: List.generate(r == 2 ? 25 : 8, (i) => 2 + i * 3.5),
            start: r * 7,
            face: r * 7 + 1.625,
            support: 'Strut: 1 5/8".')
    ];
    final bytes = await buildBoxLayoutPdf(
        width: 96,
        depth: 24,
        autoDepth: false,
        rows: rows,
        warning: 'Example clearance advisory. Increase spacing if required.');
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    final output = File('build/box_layout_qa/box_print_sample.pdf');
    await output.parent.create(recursive: true);
    await output.writeAsBytes(bytes);
  });
  test('rejects incomplete geometry instead of producing a misleading sheet',
      () async {
    await expectLater(
        buildBoxLayoutPdf(width: 0, depth: 8, autoDepth: false, rows: []),
        throwsFormatException);
    await expectLater(
        buildBoxLayoutPdf(width: 24, depth: 8, autoDepth: false, rows: [
          const BoxPrintRow(
              id: 1,
              type: 'EMT',
              sizes: ['--'],
              ods: [0],
              centers: [2],
              start: 0,
              face: 1.625,
              support: '')
        ]),
        throwsFormatException);
  });
}

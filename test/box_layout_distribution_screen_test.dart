import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_layout_distribute_dialog.dart';
import 'package:pipe_and_wire_clean/box_layout_file.dart';
import 'package:pipe_and_wire_clean/pw_file_button.dart';
import 'box_layout_group_screen_test.dart'
    show openDrawing, painter, drawing, tapControl;

BoxDistributionPreviewPainter preview(WidgetTester t) => t
    .widget<CustomPaint>(find.byKey(const ValueKey('box-distribute-preview')))
    .painter! as BoxDistributionPreviewPainter;

Future<void> selectEnds(WidgetTester t, int last) async {
  await t
      .longPressAt(drawing(t).localToGlobal(painter(t).g.center(0) as Offset));
  await t.pump(const Duration(milliseconds: 400));
  await tapControl(t, 'box-select-pipe-$last');
  await tapControl(t, 'box-distribute-between');
}

void main() {
  testWidgets(
      'preview/cancel preserve layout; Apply fixes endpoints, exports and undoes once',
      (t) async {
    final calls =
        await openDrawing(t, sizes: ['1', '2', '2'], marks: [4, 7, 12]);
    final before = List<double>.from(painter(t).rows[0].centers);
    await selectEnds(t, 2);
    final proposed = preview(t).preview.centers;
    expect(proposed[0], before[0]);
    expect(proposed[2], before[2]);
    expect(proposed[1], isNot(closeTo(before[1], 1e-6)));
    expect(painter(t).rows[0].centers, before);
    await t.runAsync(() async {
      final boundary = t.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('group-capture')));
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory('build/box_group_qa').createSync(recursive: true);
      File('build/box_group_qa/distribution.png')
          .writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
    await tapControl(t, 'box-distribute-cancel');
    expect(painter(t).rows[0].centers, before);
    await tapControl(t, 'box-distribute-between');
    await tapControl(t, 'box-distribute-apply');
    expect(painter(t).rows[0].centers, proposed);
    t
        .widget<PwFileButton>(find.byKey(const ValueKey('box-expanded-print')))
        .onSelected(PwFileAction.share);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    final packet = BoxLayoutFile.decode((calls
        .singleWhere((c) => c.method == 'shareFile')
        .arguments as Map)['text'] as String);
    expect(packet.layout['rows'][0][7], proposed);
    await tapControl(t, 'box-expanded-undo');
    expect(painter(t).rows[0].centers, before);
    expect(t.takeException(), isNull);
    await tapControl(t, 'box-expanded-close');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('adjacent endpoints explain why Apply is disabled', (t) async {
    await openDrawing(t);
    await selectEnds(t, 1);
    expect(find.textContaining('at least one conduit between'), findsOneWidget);
    expect(
        t
            .widget<FilledButton>(
                find.byKey(const ValueKey('box-distribute-apply')))
            .onPressed,
        isNull);
    await tapControl(t, 'box-distribute-cancel');
    expect(t.takeException(), isNull);
    await tapControl(t, 'box-expanded-close');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'small phone preview rejects overlapping centers and offers valid clear gaps',
      (t) async {
    await openDrawing(t,
        sizes: ['1/2', '4', '4', '1/2'],
        marks: [4, 7, 12, 14],
        screen: const Size(320, 568),
        textScale: 1.3);
    final before = List<double>.from(painter(t).rows[0].centers);
    await selectEnds(t, 3);
    expect(preview(t).preview.canApply, isTrue);
    await tapControl(t, 'box-distribute-centers');
    expect(preview(t).preview.canApply, isFalse);
    expect(
        t
            .widget<FilledButton>(
                find.byKey(const ValueKey('box-distribute-apply')))
            .onPressed,
        isNull);
    await tapControl(t, 'box-distribute-gaps');
    expect(
        t
            .widget<FilledButton>(
                find.byKey(const ValueKey('box-distribute-apply')))
            .onPressed,
        isNotNull);
    expect(find.byKey(const ValueKey('box-distribute-apply')).hitTestable(),
        findsOneWidget);
    await tapControl(t, 'box-distribute-cancel');
    expect(painter(t).rows[0].centers, before);
    expect(t.takeException(), isNull);
    await tapControl(t, 'box-expanded-close');
    await t.pumpWidget(const SizedBox());
  });
}

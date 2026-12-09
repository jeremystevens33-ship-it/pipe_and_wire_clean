import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/kick_90.dart';
import 'package:pipe_and_wire_clean/kick_angle_preview.dart';

void main() {
  for (final spec in [
    (const Size(390, 844), 1.0),
    (const Size(320, 568), 1.3)
  ]) {
    testWidgets(
        'Kick angle preview/cancel/apply preserves other inputs ${spec.$1}',
        (t) async {
      SharedPreferences.setMockInitialValues({});
      t.view.physicalSize = spec.$1;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(MaterialApp(
          builder: (c, child) => MediaQuery(
              data: MediaQuery.of(c)
                  .copyWith(textScaler: TextScaler.linear(spec.$2)),
              child: child!),
          home: const RepaintBoundary(key: ValueKey('kick-review-image'), child: Kick90Screen())));
      Future<void> capture(String name) async {
        if (spec.$1.width != 390) return;
        await t.runAsync(() async {
        final boundary = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('kick-review-image')));
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('build/kick_preview_qa/$name.png');
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
        });
      }
      Future<void> tap(Finder finder) async {
        await t.ensureVisible(finder);
        await t.pump();
        await t.tap(finder);
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
      }

      await tap(find.text('Select Pipe Size').last);
      await tap(find.text('3/4"').last);
      await tap(find.text('Select Bender Brand').last);
      await tap(find.text('Ideal 74-032').last);
      final dynamic state = t.state(find.byType(Kick90Screen));
      state.stubCtrl.text = '12';
      state.kickCtrl.text = '3';
      state.angleCtrl.text = '45';
      state.legCtrl.text = '65';
      state.calculate();
      await t.pump();
      final before = [state.markAOut, state.markBOut, state.markCOut];
      await tap(find.text('Check bender fit before bending'));
      await tap(find.byKey(const ValueKey('kick-angle-toggle')));
      for (final angle in [30.0, 45.0, 60.0]) {
        expect(
            t
                .widget<ChoiceChip>(find.byKey(ValueKey('kick-angle-$angle')))
                .onSelected,
            isNull);
      }
      for (final angle in [10.0, 15.0, 22.5]) {
        expect(
            t
                .widget<ChoiceChip>(find.byKey(ValueKey('kick-angle-$angle')))
                .onSelected,
            isNotNull);
      }
      await tap(find.byKey(const ValueKey('kick-angle-15.0')));
      expect(find.textContaining('End of 90 to start of kick:'), findsOneWidget);
      expect(find.byKey(const ValueKey('kick-angle-toggle')), findsOneWidget);
      await capture('angle-buttons');
      expect([state.markAOut, state.markBOut, state.markCOut], before);
      expect(state.angleCtrl.text, '45');
      await tap(find.byKey(const ValueKey('kick-angle-cancel')));
      expect(find.byKey(const ValueKey('kick-angle-preview')), findsNothing);
      expect([state.markAOut, state.markBOut, state.markCOut], before);
      await tap(find.byKey(const ValueKey('kick-angle-toggle')));
      await tap(find.byKey(const ValueKey('kick-angle-22.5')));
      final preview = t.widget<KickAnglePreview>(find.byType(KickAnglePreview));
      final expected = preview.options.singleWhere((o) => o.angle == 22.5);
      await tap(find.byKey(const ValueKey('kick-angle-apply')));
      expect(state.angleCtrl.text, '22.5°');
      expect(state.stubCtrl.text, '12');
      expect(state.kickCtrl.text, '3');
      expect(state.legCtrl.text, '65');
      expect(state.markAOut, before[0]);
      expect(state.markBOut, state.fmtInches(expected.markB));
      expect(state.markCOut, state.fmtInches(expected.cutLength));
      expect(find.byKey(const ValueKey('kick-angle-preview')), findsNothing);
      await tap(find.byKey(const ValueKey('kick-result-measuring-end')));
      final pipeRect = t.getRect(find.byKey(const ValueKey('kick-result-straight-pipe')));
      final labelRect = t.getRect(find.byKey(const ValueKey('kick-result-measuring-end')));
      expect(labelRect.top - pipeRect.bottom, greaterThanOrEqualTo(4));
      await capture('result-spacing');
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}

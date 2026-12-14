import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/triangle_calculator.dart';

void main() {
  testWidgets('Triangle keeps the chosen dimension when experimenting',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(const MaterialApp(home: TriangleCalculator()));

    Future<void> tap(Finder target) async {
      await t.ensureVisible(target);
      await t.tap(target);
      await t.pump();
    }

    Future<void> text(String label) => tap(find.text(label));
    Finder fieldButton(String field) =>
        find.byKey(ValueKey('triangle-field-$field'));
    Color fieldBorder(String field) =>
        ((t.widget<Container>(fieldButton(field)).decoration as BoxDecoration)
                .border as Border)
            .top
            .color;
    Finder lock(String field) => find.descendant(
        of: fieldButton(field), matching: find.byIcon(Icons.lock_outline));
    Future<void> keep(String field) async {
      await tap(fieldButton(field));
      expect(lock(field), findsOneWidget);
      expect(find.text('Edit mode · ${field.toUpperCase()} locked'),
          findsOneWidget);
    }

    TriangleDiagram diagram() => t.widget(find.byType(TriangleDiagram));

    await text('Adj');
    await text('1');
    await text('2');
    await text('✓');
    await text('Opp');
    await text('6');
    await text('✓');
    expect(diagram().angleValue, '26.57°');
    expect(diagram().riseOverRun, .5);
    expect(find.byIcon(Icons.lock_outline), findsNothing);
    expect(find.text('Edit mode'), findsNothing);
    expect(find.byType(ChoiceChip), findsNothing);

    await tap(fieldButton('angle'));
    expect(find.text('Edit mode'), findsOneWidget);
    expect(find.text('Lock another value to continue'), findsOneWidget);
    expect(find.text('ANG = 26.57°'), findsNothing);
    expect(lock('angle'), findsNothing);
    for (final option in ['adj', 'opp', 'hyp']) {
      expect(fieldBorder(option), Colors.orangeAccent);
    }
    expect(fieldBorder('angle'), isNot(Colors.orangeAccent));
    await text('30°');
    expect(find.text('Lock another value to continue'), findsOneWidget);
    await keep('adj');
    expect(find.text('Enter value for ANGLE'), findsOneWidget);
    await tap(fieldButton('opp'));
    expect(find.text('Enter value for OPP'), findsOneWidget);
    expect(find.textContaining('Enter value for OPP:'), findsNothing);
    await tap(fieldButton('angle'));
    await text('30°');
    await text('✓');
    expect(diagram().adjValue, '12"');
    expect(diagram().oppValue, '6 15/16"');
    expect(diagram().riseOverRun, closeTo(math.tan(math.pi / 6), 1e-9));
    await t.pump(const Duration(milliseconds: 240));
    final painted = t.widget<CustomPaint>(find.descendant(
        of: find.byType(TriangleDiagram), matching: find.byType(CustomPaint)));
    final dynamic painter = painted.painter;
    final bounds = painter.bounds as Rect;
    expect(bounds.height / bounds.width, closeTo(math.tan(math.pi / 6), 1e-9));

    final rise = diagram().oppValue;
    await tap(fieldButton('angle'));
    await keep('opp');
    await text('45°');
    await text('✓');
    expect(diagram().oppValue, rise);
    expect(diagram().adjValue, rise);
    await text('Clear');
    expect(lock('opp'), findsNothing);
    await text('MR');
    expect(find.byIcon(Icons.lock_outline), findsNothing);
    expect(diagram().adjValue, rise);

    final hyp = diagram().hypValue;
    await tap(fieldButton('angle'));
    await keep('hyp');
    await text('10°');
    await text('✓');
    await t.pump(const Duration(milliseconds: 240));
    expect(diagram().hypValue, hyp);
    expect(diagram().angleValue, '10°');
    expect(
        find.byKey(const ValueKey('triangle-diagram-frame')), findsOneWidget);
    final shallowPaint = t.widget<CustomPaint>(find.descendant(
        of: find.byType(TriangleDiagram), matching: find.byType(CustomPaint)));
    final dynamic shallowPainter = shallowPaint.painter;
    final shallowBounds = shallowPainter.bounds as Rect;
    final labels = shallowPainter.labels as ({
      Offset adj,
      Offset opp,
      Offset hyp,
      Offset angle
    });
    expect(labels.hyp.dx, shallowBounds.center.dx);
    expect(labels.adj.dy, greaterThan(shallowBounds.bottom));
    expect(labels.hyp.dy + 15 + 8, lessThan(shallowBounds.center.dy - 8));
    expect(shallowBounds.height / shallowBounds.width,
        closeTo(math.tan(math.pi / 18), 1e-9));

    await text('Clear');
    await tap(fieldButton('angle'));
    await text('10°');
    await text('✓');
    await tap(fieldButton('opp'));
    await text('4');
    await text('✓');
    await t.pump(const Duration(milliseconds: 300));
    expect(diagram().oppValue, '4"');
    expect(find.byIcon(Icons.lock_outline), findsNothing);
    final fourInchPaint = t.widget<CustomPaint>(find.descendant(
        of: find.byType(TriangleDiagram), matching: find.byType(CustomPaint)));
    final dynamic fourInchPainter = fourInchPaint.painter;
    final fourInchBounds = fourInchPainter.bounds as Rect;
    expect(fourInchPainter.insideOppositeWidth, isNotNull);
    expect(fourInchBounds.width,
        greaterThan(t.getSize(find.byType(TriangleDiagram)).width - 14 - 82));
    expect(find.textContaining('Shrink =').hitTestable(), findsOneWidget);
    await tap(fieldButton('opp'));
    expect(lock('opp'), findsNothing);
    expect(fieldBorder('angle'), Colors.orangeAccent);
    await keep('angle');
    expect(find.text('Enter value for OPP'), findsOneWidget);
    await text('5');
    await text('✓');
    expect(diagram().oppValue, '5"');
    expect(diagram().angleValue, '10°');
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
  });

  testWidgets('OPP moves inside at 22½° and 30° when it clears the lines',
      (t) async {
    for (final angle in [22.5, 30.0, 45.0, 3.0]) {
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 374,
              child: TriangleDiagram(
                  height: 225,
                  oppValue: '10"',
                  riseOverRun: math.tan(angle * math.pi / 180)),
            ),
          ),
        ),
      ));
      await t.pumpAndSettle();
      final paint = t.widget<CustomPaint>(find.descendant(
          of: find.byType(TriangleDiagram),
          matching: find.byType(CustomPaint)));
      final dynamic painter = paint.painter;
      final bounds = painter.bounds as Rect;
      expect(bounds.center.dx,
          closeTo(t.getSize(find.byType(TriangleDiagram)).width / 2, .01));
      final labels = painter.labels as ({
        Offset adj,
        Offset opp,
        Offset hyp,
        Offset angle
      });
      final insideWidth = painter.insideOppositeWidth as double?;
      if (angle == 22.5 || angle == 30) {
        expect(insideWidth, isNotNull);
        expect(labels.opp.dx, lessThan(bounds.right));
        final leftEdge = labels.opp.dx - insideWidth!;
        final slopeY = bounds.bottom -
            (leftEdge - bounds.left) * bounds.height / bounds.width;
        expect(labels.opp.dy - 8, greaterThan(slopeY));
        expect(labels.opp.dy + 15 + 8, lessThan(bounds.bottom));
      } else {
        expect(insideWidth, isNull);
        expect(labels.opp.dx, greaterThan(bounds.right));
      }
    }
  });

  testWidgets('The opening diagram is wide and Help explains locking',
      (t) async {
    t.view.physicalSize = const Size(432, 960);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(const MaterialApp(home: TriangleCalculator()));

    final diagram = find.byType(TriangleDiagram);
    final paint = t.widget<CustomPaint>(
        find.descendant(of: diagram, matching: find.byType(CustomPaint)));
    final dynamic painter = paint.painter;
    final bounds = painter.bounds as Rect;
    expect(bounds.width, greaterThan(t.getSize(diagram).width * .82));
    expect(bounds.height / bounds.width, closeTo(math.tan(math.pi / 6), 1e-9));
    expect(painter.insideOppositeWidth, isNotNull);
    expect(t.widget<TriangleDiagram>(diagram).angleValue, isNull);
    expect(bounds.contains(painter.labels.adj as Offset), isTrue);

    await t.tap(find.text('Angle'));
    await t.pump();
    await t.tap(find.text('30°'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    final dynamic afterAngle = t.widget<CustomPaint>(
        find.descendant(of: diagram, matching: find.byType(CustomPaint))).painter;
    expect(afterAngle.bounds as Rect, bounds);
    expect(bounds.contains(afterAngle.labels.adj as Offset), isTrue);

    for (final label in ['✓', 'Hyp', '1', '2', '✓']) {
      final target = find.text(label);
      await t.ensureVisible(target);
      await t.tap(target);
      await t.pump();
    }
    await t.pump(const Duration(milliseconds: 300));
    final dynamic afterSolve = t.widget<CustomPaint>(
        find.descendant(of: diagram, matching: find.byType(CustomPaint))).painter;
    expect(t.widget<TriangleDiagram>(diagram).hypValue, '12"');
    final solvedBounds = afterSolve.bounds as Rect;
    expect(solvedBounds.width, closeTo(bounds.width, .01));
    expect(solvedBounds.height, closeTo(bounds.height, .01));
    expect(solvedBounds.contains(afterSolve.labels.adj as Offset), isTrue);
    expect(find.byType(RulerPad), findsNothing);

    await t.tap(find.text('Clear'));
    await t.pump();
    await t.tap(find.text('Angle'));
    await t.pump();
    final pad = find.byType(RulerPad);
    Offset keyCenter(String label) =>
        t.getCenter(find.descendant(of: pad, matching: find.text(label)));
    final ten = keyCenter('10°');
    final zero = keyCenter('0');
    final fifteen = keyCenter('15°');
    expect(ten.dy, zero.dy);
    expect(zero.dy, fifteen.dy);
    expect(zero.dx, inExclusiveRange(ten.dx, fifteen.dx));
    final half = keyCenter('22 ½°');
    expect(half.dy, greaterThan(ten.dy));
    expect(keyCenter('30°').dy, half.dy);
    expect(keyCenter('45°').dy, half.dy);
    expect(find.text('60°'), findsNothing);

    await t.tap(find.text('22 ½°'));
    await t.pump();
    expect(t.widget<TriangleDiagram>(diagram).angleValue, '22 ½°');
    await t.tap(find.text('✓'));
    await t.pump();
    expect(t.widget<TriangleDiagram>(diagram).angleValue, '22 ½°');

    await t.tap(find.byIcon(Icons.info_outline));
    await t.pump();
    await t.pump(const Duration(milliseconds: 350));
    expect(find.text('Try a different measurement'), findsOneWidget);
    expect(find.textContaining('tap Adj to lock 12″'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Diagram adapts to screen height and results hide the keypad',
      (t) async {
    t.view.physicalSize = const Size(432, 960);
    t.view.devicePixelRatio = 1;
    t.view.padding = const FakeViewPadding(top: 62, bottom: 34);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPadding);

    Widget app(TargetPlatform platform) => MaterialApp(
          theme: ThemeData(platform: platform),
          home: const TriangleCalculator(),
        );
    final diagram = find.byType(TriangleDiagram);
    await t.pumpWidget(app(TargetPlatform.android));
    expect(t.widget<TriangleDiagram>(diagram).fitSideLabelsInside, isFalse);

    t.view.physicalSize = const Size(402, 874);
    await t.pump();
    final openingHeight = t.getSize(diagram).height;
    expect(openingHeight, greaterThan(200));
    expect(t.widget<TriangleDiagram>(diagram).fitSideLabelsInside, isTrue);

    await t.pumpWidget(app(TargetPlatform.iOS));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.getSize(diagram).height, openingHeight);
    expect(t.widget<TriangleDiagram>(diagram).fitSideLabelsInside, isTrue);

    Rect drawnBounds() {
      final dynamic painter = t.widget<CustomPaint>(find.descendant(
          of: diagram, matching: find.byType(CustomPaint))).painter;
      return painter.bounds as Rect;
    }

    final openingBounds = drawnBounds();
    await t.tap(find.text('Angle'));
    await t.pump();
    await t.tap(find.text('30°'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(t.widget<TriangleDiagram>(diagram).angleValue, '30°');
    expect(drawnBounds(), openingBounds);
    await t.tap(find.text('C'));
    await t.pump();

    for (final label in ['Angle', '45°', '✓', 'Opp', '8', '✓']) {
      final target = find.text(label);
      await t.ensureVisible(target);
      await t.tap(target);
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
    }
    final result = t.widget<TriangleDiagram>(diagram);
    expect(result.angleValue, '45°');
    expect(result.riseOverRun, closeTo(1, 1e-9));
    expect(result.drawingScale, 1);
    expect(t.getSize(diagram).height, openingHeight);
    expect(find.byType(RulerPad), findsNothing);
    expect(find.text('Tap a field to edit'), findsOneWidget);
    final recall = find.widgetWithText(InkWell, 'Memory Recall');
    final clear = find.widgetWithText(InkWell, 'Clear');
    expect(t.getSize(recall), t.getSize(clear));
    expect(t.getSize(clear).height, greaterThanOrEqualTo(40));
    expect(t.getTopLeft(find.text('Tap a field to edit')).dy,
        greaterThan(t.getBottomLeft(clear).dy));
    final shrinkText = find.text('Shrink = 3 5/16"');
    expect(shrinkText, findsOneWidget);
    final shrinkTile = find.ancestor(
        of: shrinkText, matching: find.byType(AnimatedContainer)).first;
    final angleTile = find.ancestor(
        of: find.text('ANG'),
        matching: find.byType(AnimatedContainer)).first;
    expect(t.widget<AnimatedContainer>(shrinkTile).decoration,
        t.widget<AnimatedContainer>(angleTile).decoration);
    expect(t.getSize(shrinkTile).width, greaterThan(t.getSize(angleTile).width));
    final dynamic painter = t.widget<CustomPaint>(find.descendant(
        of: diagram, matching: find.byType(CustomPaint))).painter;
    final bounds = painter.bounds as Rect;
    expect(bounds.contains(painter.labels.adj as Offset), isTrue);
    expect(bounds.contains(painter.labels.opp as Offset), isTrue);
    expect((painter.labels.angle as Offset).dy, bounds.bottom - 27);

    t.view.physicalSize = const Size(432, 960);
    await t.pumpWidget(app(TargetPlatform.android));
    await t.pump(const Duration(milliseconds: 400));
    expect(t.widget<TriangleDiagram>(diagram).fitSideLabelsInside, isFalse);
    expect(find.byType(RulerPad), findsNothing);
    expect(recall.hitTestable(), findsOneWidget);
    expect(clear.hitTestable(), findsOneWidget);
    expect(t.widget<AnimatedContainer>(shrinkTile).decoration,
        t.widget<AnimatedContainer>(angleTile).decoration);

    t.view.physicalSize = const Size(402, 874);
    await t.pumpWidget(app(TargetPlatform.iOS));
    await t.tap(find.byKey(const ValueKey('triangle-field-angle')));
    await t.pump();
    expect(find.byType(RulerPad), findsOneWidget);
    expect(find.text('Lock another value to continue'), findsOneWidget);
    expect(t.getSize(diagram).height, openingHeight);
    expect(t.takeException(), isNull);
  });

  testWidgets('The adjacent label stays below a shallow compact triangle',
      (t) async {
    await t.pumpWidget(const MaterialApp(
      home: Center(
        child: SizedBox(
          width: 386,
          child: TriangleDiagram(
            height: 244,
            riseOverRun: .17632698,
            angleValue: '10°',
            adjValue: '17"',
            oppValue: '3"',
            hypValue: '17 1/4"',
            fitSideLabelsInside: true,
          ),
        ),
      ),
    ));
    final dynamic painter = t.widget<CustomPaint>(find.descendant(
        of: find.byType(TriangleDiagram),
        matching: find.byType(CustomPaint))).painter;
    expect((painter.labels.adj as Offset).dy, greaterThan(painter.bounds.bottom as double));
    expect(t.takeException(), isNull);
  });

  testWidgets('Triangle resizes when lengths change at a fixed angle',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(const MaterialApp(home: TriangleCalculator()));

    Future<void> press(String text) async {
      final button = find.text(text);
      await t.ensureVisible(button);
      await t.tap(button);
      await t.pump();
    }

    Rect bounds() {
      final paint = t.widget<CustomPaint>(find.descendant(
          of: find.byType(TriangleDiagram),
          matching: find.byType(CustomPaint)));
      final dynamic painter = paint.painter;
      return painter.bounds as Rect;
    }

    await press('Angle');
    await press('30°');
    await press('✓');
    await press('Opp');
    await press('1');
    await press('6');
    await press('✓');
    await t.pump(const Duration(milliseconds: 300));
    var previous = bounds();
    for (final (length, grows) in [
      ('8', false),
      ('4', false),
      ('2', false),
      ('8', true)
    ]) {
      await press('Opp');
      await press('Angle');
      await press(length);
      await press('✓');
      await t.pump(const Duration(milliseconds: 300));
      final next = bounds();
      expect(next.height,
          grows ? greaterThan(previous.height) : lessThan(previous.height));
      expect(next.height / next.width, closeTo(math.tan(math.pi / 6), 1e-9));
      previous = next;
    }
    expect(t.takeException(), isNull);
  });
}

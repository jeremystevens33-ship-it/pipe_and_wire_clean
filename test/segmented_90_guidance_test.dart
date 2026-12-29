import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/segmented_90_plus_radius_screen.dart';
import 'package:pipe_and_wire_clean/keypad_5.dart' show NumericInputKeypad;
import 'package:pipe_and_wire_clean/keypad_6.dart' show AlphaInputKeypad;
import 'package:pipe_and_wire_clean/bending_data.dart' show BenderStore;
import 'package:pipe_and_wire_clean/bender_picker_dialog.dart' show BenderPickerDialog;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/rack_state.dart';

void main() {
  testWidgets('rigid single-piece segmented stub shifts shot centers and cut', (t) async {
    SharedPreferences.setMockInitialValues({
      'last_bending_setup_v1': '{"brand":"Greenlee 1818","size":"1.0","type":"rigid"}',
      'rigid_offset_allowances_v1_1.0': ['+3/4|-3/8'],
    });
    await t.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(const MaterialApp(home: Segmented90PlusRadiusScreen()));
    await t.pump();
    await t.pump(const Duration(milliseconds: 450));
    await t.tap(find.text('Use Previous'));
    await t.pump();
    final dynamic state = t.state(find.byType(Segmented90PlusRadiusScreen));
    state.radiusCtrl.text = '24';
    state.measurement1Ctrl.text = '40';
    state.measurement2Ctrl.text = '12';
    state.measurement3Ctrl.text = '60';
    state.calculate();
    await t.pump();
    await t.pump(const Duration(milliseconds: 450));
    List<double> marks() => [state.markAOut, state.markBOut, state.markCOut]
      .map((value) => RackState.parseInches(value as String)).toList();
    final base = marks();
    Future<void> tap(String text) async {
      final finder = find.text(text).last;
      await t.pump(const Duration(milliseconds: 700));
      await t.pump();
      await t.ensureVisible(finder);
      await t.pump();
      await t.tap(finder);
      await t.pump();
      await t.pump(const Duration(milliseconds: 450));
    }
    await tap('Rigid cut length adjustments');
    expect(find.text('Stub end'), findsOneWidget);
    expect(t.getCenter(find.text('START')).dx,
        lessThan(t.getCenter(find.text('END')).dx));
    await tap('Use saved allowances');
    await tap('Start +3/4″ / End -3/8″');
    await tap('Apply');
    expect(marks(), [base[0] + .75, base[1] + .75, base[2] + .375]);
    await tap('Rigid allowances applied · Edit');
    await tap('Clear');
    expect(marks(), base);
  });

  testWidgets(
      'stubbed 90 confirms each field, shows tips and flags a mark before the pipe end',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    const screenSize = Size(390, 780);
    const bottomInset = 24.0;
    await t.binding.setSurfaceSize(screenSize);
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          padding: const EdgeInsets.only(bottom: bottomInset),
          viewPadding: const EdgeInsets.only(bottom: bottomInset),
        ),
        child: child!,
      ),
      home: const Segmented90PlusRadiusScreen(),
    ));
    await t.pump();
    expect(find.text('Show tips'), findsOneWidget);
    expect(find.textContaining('Select pipe type and size.'), findsNothing);
    Future<void> tap(Finder target) async {
      await t.ensureVisible(target);
      await t.pump();
      await t.tap(target);
      await t.pump();
      await t.pump(const Duration(milliseconds: 350));
    }

    Future<void> enter(String label, String digits,
        {bool confirm = true}) async {
      await tap(find.byKey(ValueKey('segmented-field-$label')));
      expect(find.byType(NumericInputKeypad), findsOneWidget);
      expect(t.getBottomRight(find.byType(NumericInputKeypad)).dy,
          lessThanOrEqualTo(screenSize.height - bottomInset));
      expect(find.text('Show tips'), findsOneWidget);
      for (final digit in digits.split('')) {
        t
            .widget<NumericInputKeypad>(find.byType(NumericInputKeypad))
            .onTap(digit);
        await t.pump();
      }
      if (!confirm) return;
      final check = find.descendant(
          of: find.byType(NumericInputKeypad),
          matching: find.byIcon(Icons.check_circle));
      await tap(check);
      expect(find.byType(NumericInputKeypad), findsNothing);
    }

    await tap(find.text('Show tips'));
    expect(find.textContaining('Select pipe type and size.'), findsOneWidget);
    await tap(find.text('Hide tips'));
    expect(t.getCenter(find.text('Stub 90')).dx,
        lessThan(t.getCenter(find.text('Arc Only')).dx));
    expect(find.text('Bending Method'), findsNothing);
    expect(find.text('Reverse feed for each piece’s last shot'), findsNothing);
    await tap(find.text('Select Pipe Size'));
    await t.tap(find.text('1"'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 350));
    expect(find.text('Create / Edit Custom Bender'), findsNothing);
    await tap(find.text('Select Bender Brand'));
    await tap(find.text('Create / Edit Custom Bender'));
    await tap(find.descendant(
      of: find.ancestor(of: find.text('Radius / CLR'), matching: find.byType(Row)).first,
      matching: find.byType(GestureDetector),
    ).first);
    t.widget<NumericInputKeypad>(find.byType(NumericInputKeypad)).onTap('5');
    await t.pump();
    await tap(find.text('Save Custom Bender'));
    final namePad = t.widget<AlphaInputKeypad>(find.byType(AlphaInputKeypad));
    namePad.onTap('Test shoe');
    await t.pump();
    namePad.onTap('✔');
    await t.pump();
    await t.pump(const Duration(milliseconds: 350));
    expect((await BenderStore.load()).single.clr, 5);
    expect(find.textContaining('Test shoe'), findsOneWidget);
    expect(find.text('Use centerline'), findsNothing);
    await tap(find.text('Stub 90'));
    expect(find.text('Use centerline'), findsOneWidget);
    expect(find.text('Reverse feed for each piece’s last shot'), findsNothing);
    await tap(find.text('Change Bender'));
    final savedBender = find.text('Test shoe (custom)');
    await t.scrollUntilVisible(savedBender, 220, scrollable: find.descendant(
      of: find.byType(BenderPickerDialog), matching: find.byType(Scrollable)));
    await t.longPress(savedBender);
    await t.pump();
    await t.pump(const Duration(milliseconds: 350));
    await tap(find.text('EDIT'));
    expect(find.text('Radius / CLR'), findsOneWidget);
    await tap(find.text('Cancel'));
    await tap(find.text('Next'));
    await enter('Measured Radius', '48', confirm: false);
    final radius = t.widget<TextField>(find.descendant(
        of: find.byKey(const ValueKey('segmented-field-Radius')),
        matching: find.byType(TextField)));
    expect(radius.controller!.text, '48');
    expect(radius.decoration!.suffixText, '"');
    await tap(find.text('Show tips'));
    expect(find.textContaining('Choose Surface & Support'), findsOneWidget);
    await tap(find.text('Hide tips'));
    await tap(find.text('Strut'));
    expect(find.byType(NumericInputKeypad), findsOneWidget);
    expect(t.getBottomRight(find.text('Next')).dy,
        lessThan(t.getTopLeft(find.text('Show tips')).dy));
    await tap(find.text('Next'));
    await enter('Stub Height', '36');
    await tap(find.text('Next'));
    expect(find.text('Enter a stub height and choose a shot count.'),
        findsOneWidget);
    expect(find.text('Review your bend'), findsNothing);
    expect(t.getTopLeft(find.text('Leg Length (opt)')).dy,
        lessThan(t.getTopLeft(find.text('Shot Count')).dy));
    await tap(find.text('Custom'));
    final keypad = find.byType(NumericInputKeypad);
    expect(keypad, findsOneWidget);
    t.widget<NumericInputKeypad>(keypad).onTap('2');
    t.widget<NumericInputKeypad>(keypad).onTap('2');
    await t.pump();
    expect(find.text('Custom\n22'), findsOneWidget);
    await tap(
        find.descendant(of: keypad, matching: find.byIcon(Icons.check_circle)));
    expect(keypad, findsNothing);
    await enter('Leg Length (opt)', '60', confirm: false);
    await tap(find.text('18 / 5°'));
    await tap(find.text('Next'));
    expect(find.text('Review your bend'), findsOneWidget);
    await tap(find.text('Centerline Radius'));
    expect(
        find.textContaining('For the selected inside surface'), findsOneWidget);
    await tap(find.text('Hide tips'));
    expect(find.byType(NumericInputKeypad), findsNothing);
    await tap(find.text('4. CALCULATE'));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump();
    expect(find.text('3. BENDING DETAILS'), findsNothing);
    final warning = find.byKey(const ValueKey('segmented-layout-warning'));
    await t.ensureVisible(warning);
    expect(warning, findsOneWidget);
    expect(find.text('-8 7/16"'), findsOneWidget);
    expect(t.widget<Text>(find.text('-8 7/16"')).style!.color, Colors.amber);
    expect(find.textContaining('Do not use these marks.'), findsOneWidget);
    await tap(find.text('Edit bending details'));
    await tap(find.text('1. CONDUIT & MODE'));
    await tap(find.text('Change Bender'));
    await tap(find.byKey(const ValueKey('bender-vendor-Greenlee')));
    await tap(find.text('842'));
    await t.pump(const Duration(milliseconds: 150));
    await t.pump(const Duration(milliseconds: 350));
    expect(find.byType(BenderPickerDialog), findsNothing);
    expect(find.textContaining('Greenlee 842'), findsOneWidget);
    expect(t.getCenter(find.text('Use notch')).dx,
        lessThan(t.getCenter(find.text('Use centerline')).dx));
    await tap(find.text('Use notch'));
    await tap(find.text('Show tips'));
    expect(find.textContaining('45° notch or teardrop'), findsOneWidget);
    expect(find.textContaining('automatically converts'), findsOneWidget);
    expect(find.textContaining('USE HOOK'), findsNothing);
    expect(find.textContaining('USE CENTERLINE'), findsOneWidget);
    expect(find.textContaining('Use the factory mark'), findsOneWidget);
    await tap(find.text('Hide tips'));
    await tap(find.text('Next'));
    await tap(find.text('Next'));
    await enter('Stub Height', '60');
    await tap(find.text('Next'));
    await tap(find.text('4. CALCULATE'));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump();
    expect(
        find.byKey(const ValueKey('segmented-layout-warning')), findsNothing);
    expect(find.text('15 9/16"'), findsOneWidget);
    await tap(find.text('Centerline Radius'));
    expect(
        find.textContaining('For the selected inside surface'), findsOneWidget);
    await tap(find.text('Bend Midpoint (approx.)'));
    expect(find.textContaining('between the two middle shots'), findsOneWidget);
    await tap(find.text('Hide tips'));
    await tap(find.text('Show tips'));
    expect(find.textContaining('Bonus tip'), findsOneWidget);
    expect(find.textContaining('Mark C is the cut length'), findsOneWidget);
    expect(find.textContaining('angle for each shot'), findsOneWidget);
    expect(find.textContaining('between the two middle shots'), findsNothing);
    await tap(find.text('Show all marks'));
    expect(find.text('Shot 1'), findsOneWidget);
    expect(find.text('Shot 18'), findsOneWidget);
    expect(find.text('Shot 19'), findsNothing);
    expect(find.textContaining('Tape from the stub end'), findsOneWidget);
    await tap(find.text('Start New Bend'));
    await tap(find.text('1"').first);
    await tap(find.text('1/2"'));
    await tap(find.text('Change Bender'));
    expect(find.text('56206'), findsOneWidget);
    await tap(find.text('Klein (Angle Setter) 51606'));
    expect(find.textContaining('Klein (Angle Setter) 51606'), findsOneWidget);
    await tap(find.text('Stub 90'));
    expect(find.text('Use notch'), findsOneWidget);
    await tap(find.byIcon(Icons.refresh));
    await tap(find.text('Rigid'));
    await tap(find.text('Select Pipe Size'));
    await t.tap(find.text('1"'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 350));
    await tap(find.text('Select Bender Brand'));
    await tap(find.text('Greenlee 1818').last);
    expect(find.text('Reverse feed for each piece’s last shot'), findsNothing);
    await tap(find.text('Arc Only'));
    expect(t.getCenter(find.text('Use hook')).dx,
        lessThan(t.getCenter(find.text('Use centerline')).dx));
    await tap(find.text('Use hook'));
    await tap(find.text('Show tips'));
    expect(find.textContaining('front edge of the hook'), findsOneWidget);
    expect(find.textContaining('USE NOTCH'), findsNothing);
    expect(find.textContaining('USE CENTERLINE'), findsOneWidget);
    await tap(find.text('Hide tips'));
    await tap(find.text('Reverse feed for each piece’s last shot'));
    await tap(find.text('Next'));
    await enter('Measured Radius', '72');
    await tap(find.text('Strut'));
    await tap(find.text('7/8"'));
    await tap(find.text('Next'));
    await tap(find.text('Arc Angle'));
    await enter('Arc Angle', '120');
    await tap(find.text('Next'));
    await tap(find.text('4. CALCULATE'));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump();
    expect(find.text('120°'), findsOneWidget);
    expect(find.text('147 9/16"'), findsOneWidget);
    expect(find.text('27 9/16"'), findsOneWidget);
    await tap(find.text('More Options'));
    expect(find.textContaining('21 shots / 5.7°'), findsOneWidget);
    await tap(find.text('Show all marks'));
    expect(find.textContaining('Piece 2 · Shot 21 · Reverse'), findsOneWidget);

    Future<void> startLengthSetup() async {
      expect(find.text('1"'), findsOneWidget);
      await tap(find.text('EMT'));
      await tap(find.text('Arc Only'));
      await tap(find.text('Next'));
      expect(find.text('Radius from Pipe Length'), findsNothing);
      await tap(find.text('From Length'));
    }

    await tap(find.text('Start New Bend'));
    await startLengthSetup();
    await enter('Pipe Length', '28', confirm: false);
    await tap(find.text('1/4'));
    await tap(find.byIcon(Icons.refresh));
    await tap(find.text('Select Pipe Size'));
    await tap(find.text('1"').last);
    await startLengthSetup();
    final pipeLengthField = find.descendant(
      of: find.byKey(const ValueKey('segmented-field-Pipe Length')),
      matching: find.byType(TextField),
    );
    expect(t.widget<TextField>(pipeLengthField).controller!.text, isEmpty);
    await enter('Pipe Length', '28', confirm: false);
    await tap(find.text('1/4'));
    await tap(find.byIcon(Icons.check_circle).last);
    await enter('Arc Angle (0–360°)', '70');
    await t.pump(const Duration(milliseconds: 350));
    expect(find.text('Radius from Pipe Length'), findsNothing);
    expect(find.text('23 11/16'), findsOneWidget);
    await tap(find.text('Next'));
    await tap(find.text('Next'));
    await tap(find.text('4. CALCULATE'));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump();
    expect(find.text('28 1/4"'), findsAtLeastNWidgets(1));
    await tap(find.text('More Options'));
    await tap(find.text('3°'));
    expect(find.textContaining('Short end room'), findsOneWidget);
    expect(find.text('23'), findsOneWidget);
    expect(find.text('Extra Stock for Bending'), findsNothing);
    expect(find.text('Final Stick Cut Length'), findsNothing);
    await tap(find.text('Fewer shots'));
    expect(find.text('22'), findsOneWidget);
    expect(find.text('70°'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}

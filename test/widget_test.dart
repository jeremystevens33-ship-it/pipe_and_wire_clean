import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/main.dart';
import 'package:pipe_and_wire_clean/main_menu_screen.dart';

void main() {
  testWidgets('App opens its main menu from the welcome screen', (tester) async {
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MyApp());
    expect(find.text('Enter'), findsOneWidget);
    await tester.tap(find.text('Enter'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(MainMenuScreen), findsOneWidget);
    expect(find.text('Pipe'), findsOneWidget);
    expect(find.text('Calculators'), findsOneWidget);
    expect(find.text('Job Board'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
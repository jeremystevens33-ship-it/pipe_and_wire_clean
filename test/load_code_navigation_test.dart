import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/code_screen.dart';
import 'package:pipe_and_wire_clean/load_code_button.dart';
import 'package:pipe_and_wire_clean/code_sections/code_topic_screen.dart';
import 'package:pipe_and_wire_clean/code_sections/load_calculation_code_screen.dart';
import 'package:pipe_and_wire_clean/code_sections/service_neutral_sizing_code_screen.dart';
import 'package:pipe_and_wire_clean/code_sections/neutral_ccc_code_screen.dart';

void main() {
  testWidgets(
      'existing Loads category reaches shared dwelling and service topics',
      (t) async {
    await t.pumpWidget(const MaterialApp(
        home: CodeScreen(initialCategory: CodeCategory.loads)));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Dwelling Load Calculations'), 250);
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Dwelling Load Calculations'));
    await t.pumpAndSettle();
    await t.tap(find.text('Dwelling Load Calculations'));
    await t.pumpAndSettle();
    expect(find.byType(LoadCalculationCodeScreen), findsOneWidget);
    final dwelling =
        t.widget<CodeTopicScreen>(find.byType(CodeTopicScreen)).topic;
    dwelling.branchLinks
        .firstWhere((link) => link.label == 'Service & Neutral Sizing')
        .onTap();
    await t.pumpAndSettle();
    expect(find.byType(ServiceNeutralSizingCodeScreen), findsOneWidget);
    final service =
        t.widget<CodeTopicScreen>(find.byType(CodeTopicScreen)).topic;
    service.branchLinks
        .firstWhere(
            (link) => link.label == 'When is the neutral current carrying?')
        .onTap();
    await t.pumpAndSettle();
    expect(find.byType(NeutralCccCodeScreen), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    await t.pageBack();
    await t.pumpAndSettle();
    await t.pageBack();
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Service & Neutral Sizing'), 250);
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Service & Neutral Sizing'));
    await t.pumpAndSettle();
    await t.tap(find.text('Service & Neutral Sizing'));
    await t.pumpAndSettle();
    expect(t.widget<CodeTopicScreen>(find.byType(CodeTopicScreen)).topic.id,
        service.id);
    expect(t.takeException(), isNull);
  });

  testWidgets('calculator NEC action opens the same dwelling Code topic',
      (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(appBar: AppBar(actions: const [LoadCodeButton()]))));
    await t.pumpAndSettle();
    await t.tap(find.text('NEC'));
    await t.pumpAndSettle();
    expect(find.byType(LoadCalculationCodeScreen), findsOneWidget);
    expect(t.widget<CodeTopicScreen>(find.byType(CodeTopicScreen)).topic.id,
        'dwelling_load_calculation');
    expect(t.takeException(), isNull);
  });
}

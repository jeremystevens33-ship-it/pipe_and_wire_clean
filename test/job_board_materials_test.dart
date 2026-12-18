import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/job_board_screen.dart';
import 'package:pipe_and_wire_clean/job_input_field.dart';
import 'package:pipe_and_wire_clean/job_material_print.dart';
import 'package:pipe_and_wire_clean/pw_pdf_preview.dart';

Finder field(String label) => find.descendant(
    of: find.byWidgetPredicate(
        (w) => w is JobInputField && w.decoration.labelText == label),
    matching: find.byType(TextFormField));

void main() {
  testWidgets('Material share preview uses clear quantities without statuses',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'job_board_v1': jsonEncode({
        'tasks': [
          BoardTask(
              id: 'lighting',
              title: 'Lighting rough-in',
              location: 'East corridor',
              materials: [
                JobMaterial(
                    name: 'THHN wire',
                    quantity: '100',
                    unit: 'feet',
                    size: '#12 AWG',
                    category: 'Wire',
                    specification: 'Black, stranded')
              ]).toJson()
        ],
        'daily': [],
        'generalMaterials': [
          JobMaterial(
                  name: 'EMT',
                  size: '1"',
                  quantity: '60',
                  category: 'Pipe',
                  unit: 'feet')
              .toJson(),
          JobMaterial(
                  name: 'Rigid threadless coupling',
                  size: '1"',
                  quantity: '12',
                  category: 'Couplings',
                  state: 'Purchased')
              .toJson(),
        ],
      }),
      'pipe_wire_crew_v1': jsonEncode({
        'job': 'Riverside Renovation',
        'name': 'Jeremy',
        'foreman': true,
        'roster': [],
        'reports': [],
        'applied': []
      }),
    });
    await tester.pumpWidget(const MaterialApp(home: JobBoardScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2. Job materials'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Share job materials'));
    await tester.pumpAndSettle();
    final preview = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(preview.data, contains('60 ft\u2007 — 1" EMT'));
    expect(
        preview.data,
        contains(
            '12 ea\u2007 — 1" Rigid threadless\n${'\u2007' * 11}coupling'));
    expect(preview.data, isNot(contains('Needed')));
    expect(preview.data, isNot(contains('Purchased')));
    expect(preview.data, startsWith('Job Materials\n'));
    expect(
        preview.data,
        contains(
            '100 ft — #12 AWG THHN wire\n${'\u2007' * 11}Black, stranded'));
    for (final label in [
      'Riverside Renovation',
      'PIPE & WIRE',
      'UNASSIGNED MATERIALS',
      'LIGHTING ROUGH-IN',
      'East corridor'
    ]) {
      expect(preview.data, isNot(contains(label)));
    }
    await tester.tap(find.text('Share PDF'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 1));
    final pdf = tester.widget<PwPdfPreview>(find.byType(PwPdfPreview));
    expect(String.fromCharCodes(pdf.bytes.take(5)), '%PDF-');
    expect(pdf.filename, endsWith('.pdf'));
    expect(pdf.pageFormat, jobMaterialsPageFormat);
    await tester.runAsync(() async {
      final output = File('build/pdf_qa/job_materials.pdf');
      await output.parent.create(recursive: true);
      await output.writeAsBytes(pdf.bytes);
    });
  });

  test('Plain text aligns separators and indents long descriptions and details',
      () {
    final text = formatJobMaterialsText(const [
      JobMaterialPrintRow(
          quantity: '6', unit: 'ea', size: '1"', name: 'EMT connector'),
      JobMaterialPrintRow(
          quantity: '1250',
          unit: 'ft',
          size: '#12 AWG',
          name: 'THHN wire',
          details: 'Black stranded conductor'),
      JobMaterialPrintRow(
          quantity: '12',
          unit: 'ea',
          size: '2"',
          name: 'Rigid threadless three-piece connector'),
    ], '12/17/2026');
    final lines = text.split('\n').skip(3).toList();
    final bullets = lines.where((line) => line.startsWith('•')).toList();
    expect(bullets, hasLength(3));
    final dashIndex = bullets.first.indexOf('—');
    expect(bullets.every((line) => line.indexOf('—') == dashIndex), isTrue);
    final continuation = '\u2007' * (dashIndex + 2);
    expect(
        lines
            .where((line) => !line.startsWith('•'))
            .every((line) => line.startsWith(continuation)),
        isTrue);
    expect(lines.any((line) => line.contains('Black stranded')), isTrue);
    expect(lines.any((line) => line.contains('three-piece connector')), isTrue);
  });

  test('Long material groups export across pages', () async {
    final bytes = await buildJobMaterialsPdf(
        jobName: 'Riverside Renovation',
        preparedDate: 'Dec 17, 2026',
        groups: [
          JobMaterialPrintGroup(
              title: 'Unassigned materials',
              location: '',
              rows: [
                for (var index = 1; index <= 65; index++)
                  JobMaterialPrintRow(
                      quantity: '$index',
                      unit: 'ft',
                      size: '1"',
                      name: 'EMT conduit $index',
                      details: 'For the corridor rough-in'),
              ]),
          const JobMaterialPrintGroup(
              title: 'Panel feeders',
              location: 'Electrical room',
              rows: [
                JobMaterialPrintRow(
                    quantity: '12',
                    unit: 'ea',
                    size: '2"',
                    name: 'Rigid threadless coupling')
              ]),
        ]);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    final output = File('build/pdf_qa/job_materials_long.pdf');
    await output.parent.create(recursive: true);
    await output.writeAsBytes(bytes);
  });

  test('Phone-width materials preview preserves groups and optional details',
      () async {
    final bytes = await buildJobMaterialsPdf(
        jobName: 'Riverside Renovation',
        preparedDate: 'Dec 17, 2026',
        groups: const [
          JobMaterialPrintGroup(
              title: 'Unassigned materials',
              location: '',
              rows: [
                JobMaterialPrintRow(
                    quantity: '100',
                    unit: 'ft',
                    size: '1"',
                    name: 'EMT conduit'),
                JobMaterialPrintRow(
                    quantity: '20',
                    unit: 'ea',
                    size: '1"',
                    name: 'EMT set screw connector'),
                JobMaterialPrintRow(
                    quantity: '12',
                    unit: 'ea',
                    size: '1"',
                    name: 'Rigid threadless coupling'),
                JobMaterialPrintRow(
                    quantity: '250',
                    unit: 'ft',
                    size: '#12 AWG',
                    name: 'THHN / THWN-2 wire',
                    details: 'Black, stranded'),
              ]),
          JobMaterialPrintGroup(
              title: 'Lighting rough-in',
              location: 'Level 1, East corridor',
              rows: [
                JobMaterialPrintRow(
                    quantity: '60',
                    unit: 'ft',
                    size: '3/4"',
                    name: 'EMT conduit'),
                JobMaterialPrintRow(
                    quantity: '16',
                    unit: 'ea',
                    size: '3/4"',
                    name: 'EMT coupling',
                    details: 'Set screw'),
                JobMaterialPrintRow(
                    quantity: '8',
                    unit: 'ea',
                    size: '4S',
                    name: 'Deep square box'),
                JobMaterialPrintRow(
                    quantity: '25',
                    unit: 'ea',
                    size: '10-32',
                    name: 'Screws / bolts',
                    details: 'Grounding screw kit'),
              ]),
          JobMaterialPrintGroup(
              title: 'Panel feeders',
              location: 'Electrical room',
              rows: [
                JobMaterialPrintRow(
                    quantity: '40',
                    unit: 'ft',
                    size: '2"',
                    name: 'Rigid conduit'),
                JobMaterialPrintRow(
                    quantity: '4',
                    unit: 'ea',
                    size: '2"',
                    name: 'Rigid three-piece coupling'),
                JobMaterialPrintRow(
                    quantity: '6',
                    unit: 'ea',
                    size: '3/8"',
                    name: 'Nuts',
                    details: 'Coarse thread'),
              ]),
        ]);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    final output = File('build/pdf_qa/job_materials_phone_sample.pdf');
    await output.parent.create(recursive: true);
    await output.writeAsBytes(bytes);
  });

  testWidgets(
      'General material entry persists and can be assigned without copying',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'job_board_v1': jsonEncode({
        'tasks': [BoardTask(id: 'lighting', title: 'Lighting').toJson()],
        'daily': []
      })
    });
    await tester.pumpWidget(const MaterialApp(home: JobBoardScreen()));
    await tester.pumpAndSettle();
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.text('2. Job materials'));
    await tap(find.text('Couplings'));
    await tap(find.text('EMT'));
    await tap(find.text('Type not specified'));
    await tap(find.text('1/2"'));
    await tester.enterText(field('Quantity'), '12');
    await tap(find.text('Add'));
    final prefs = await SharedPreferences.getInstance();
    Map data() => jsonDecode(prefs.getString('job_board_v1')!) as Map;
    final original =
        Map.from((data()['generalMaterials'] as List).single as Map);
    expect(original['name'], 'EMT coupling');
    expect(original['size'], '1/2"');
    expect(original['quantity'], '12');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: JobBoardScreen()));
    await tester.pumpAndSettle();
    await tap(find.text('2. Job materials'));
    await tap(find.text('Unassigned materials (1)'));
    await tap(find.text('EMT coupling • 1/2"'));
    await tap(find.text('Assign to task'));
    await tap(find.text('Unassigned materials').last);
    await tap(find.text('Lighting').last);
    await tap(find.text('Assign'));
    expect(data()['generalMaterials'], isEmpty);
    final materials = (data()['tasks'] as List).single['materials'] as List;
    expect(materials, hasLength(1));
    expect(materials.single, original);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Reopening from Completed restores a usable task even under a filter',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'job_board_v1': jsonEncode({
        'tasks': [
          BoardTask(
                  id: 'done',
                  title: 'Lighting',
                  status: 'Completed',
                  worker: 'JJ')
              .toJson()
        ],
        'daily': []
      })
    });
    await tester.pumpWidget(const MaterialApp(home: JobBoardScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1. Task list'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blocked'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();
    expect(find.textContaining('JJ'), findsNothing);
    expect(find.byTooltip('Edit task'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('complete-done')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('header-done')), findsOneWidget);
    await tester.tap(find.text('Lighting'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Task actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit task'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(field('Task name'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Workers'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

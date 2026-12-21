import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  testWidgets(
      'New jobs preserve the previous job and keep separate crews and reports',
      (tester) async {
    final originalCrew = jsonEncode({
      'name': 'Jeremy',
      'job': 'VA Parking Structure',
      'profileId': 'foreman',
      'foreman': true,
      'roster': [
        {'id': 'va-worker', 'name': 'Mike', 'phone': ''}
      ],
      'reports': [
        {'id': 'va-report', 'message': 'VA update'}
      ],
      'applied': ['va-report']
    });
    final oldBoard = {
      'tasks': [
        BoardTask(id: 'va-task', title: 'Parking conduit', worker: 'Mike')
            .toJson()
      ],
      'daily': [],
      'locations': [],
      'inventory': [],
      'generalMaterials': [],
      'materialButtons': [],
      'compactTasks': true
    };
    final outgoing = jsonEncode({
      'baseline': oldBoard,
      'changes': [
        {'id': 'va-change'}
      ]
    });
    SharedPreferences.setMockInitialValues({
      'job_board_v1': jsonEncode(oldBoard),
      'pipe_wire_crew_v1': originalCrew,
      'pipe_wire_changes_v1': outgoing
    });
    await tester.pumpWidget(const MaterialApp(home: JobBoardScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Jobs and profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New job'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Job name'), 'Malibu High School');
    await tester.tap(find.text('Create job'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('job_board_current_name_v1'), 'Malibu High School');
    expect(jsonDecode(prefs.getString('job_board_v1')!)['tasks'], isEmpty);
    expect(
        jsonDecode(prefs.getString('pipe_wire_crew_v1')!)['roster'], isEmpty);
    expect(
        jsonDecode(prefs.getString('pipe_wire_crew_v1')!)['reports'], isEmpty);
    expect(jsonDecode(prefs.getString('pipe_wire_changes_v1')!)['changes'],
        isEmpty);
    final archive = jsonDecode(prefs.getString('job_board_saved_jobs_v1')!);
    expect(archive['VA Parking Structure']['crew'], originalCrew);
    expect(archive['VA Parking Structure']['changes'], outgoing);
    final malibuCrew = jsonEncode({
      'name': 'Jeremy',
      'job': 'Malibu High School',
      'profileId': 'malibu-foreman',
      'foreman': true,
      'roster': [
        {'id': 'malibu-worker', 'name': 'Alex', 'phone': ''}
      ],
      'reports': [],
      'applied': []
    });
    await prefs.setString('pipe_wire_crew_v1', malibuCrew);
    Future<void> openJob(String name) async {
      await tester.tap(find.byTooltip('Jobs and profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open jobs'));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(
          of: find.byType(AlertDialog), matching: find.text(name)));
      await tester.pumpAndSettle();
    }

    await openJob('VA Parking Structure');
    expect(prefs.getString('pipe_wire_crew_v1'), originalCrew);
    expect(prefs.getString('pipe_wire_changes_v1'), outgoing);
    expect(jsonDecode(prefs.getString('job_board_v1')!)['tasks'][0]['title'],
        'Parking conduit');
    await openJob('Malibu High School');
    expect(prefs.getString('pipe_wire_crew_v1'), malibuCrew);
    expect(jsonDecode(prefs.getString('job_board_v1')!)['tasks'], isEmpty);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Saved location can be cancelled and the saved job reopens',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'job_board_v1': jsonEncode({
        'tasks': [
          BoardTask(id: 'existing', title: 'Lighting', location: 'Room 201')
              .toJson()
        ],
        'daily': [],
      }),
    });
    await tester.pumpWidget(const MaterialApp(home: JobBoardScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1. Task list'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ADD'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Task name'), 'New task');
    await tester.ensureVisible(find.text('Choose saved location'));
    await tester.tap(find.text('Choose saved location'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('Cancel')));
    await tester.pumpAndSettle();
    expect(find.text('New task'), findsOneWidget);
    await tester.tap(find.text('Choose saved location'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Room 201'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save current job'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Job name'), 'Room 201 rough-in');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Saved Room 201 rough-in. Open saved jobs to continue.'),
        findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(
        jsonDecode(prefs.getString('job_board_saved_jobs_v1')!)[
            'Room 201 rough-in']['board']['tasks'],
        hasLength(2));
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const MaterialApp(home: JobBoardScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1. Task list'));
    await tester.pumpAndSettle();
    expect(find.text('New task'), findsOneWidget);
    expect(find.text('Lighting'), findsOneWidget);
    final saved = Map<String, dynamic>.from(
        jsonDecode(prefs.getString('job_board_saved_jobs_v1')!));
    final other = Map<String, dynamic>.from(
        jsonDecode(jsonEncode(saved['Room 201 rough-in'])));
    other['board']['tasks'] = [
      BoardTask(id: 'other', title: 'Panel installation').toJson()
    ];
    other['crew'] = null;
    other['changes'] = null;
    saved['Second job'] = other;
    await prefs.setString('job_board_saved_jobs_v1', jsonEncode(saved));
    Future<void> openJob(String name) async {
      await tester.tap(find.byTooltip('Jobs and profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open jobs'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      if (find.text('1. Task list').evaluate().isNotEmpty) {
        await tester.tap(find.text('1. Task list'));
        await tester.pumpAndSettle();
      }
    }

    await openJob('Second job');
    expect(find.text('Panel installation'), findsOneWidget);
    await openJob('Room 201 rough-in');
    expect(find.text('New task'), findsOneWidget);
  });

  testWidgets('Save job keyboard spans the phone and keeps actions in one row',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: JobBoardScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save current job'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Type Job name'));
    await tester.pumpAndSettle();
    expect(find.text('Open saved jobs'), findsNothing);
    expect(tester.getTopLeft(find.text('q')).dx, lessThan(30));
    expect(tester.getTopRight(find.text('p')).dx, greaterThan(330));
    final done = find.text('Done');
    final cancel = find.text('Cancel');
    final save = find.text('Save');
    expect(tester.getCenter(cancel).dy, tester.getCenter(done).dy);
    expect(tester.getCenter(save).dy, tester.getCenter(done).dy);
    await tester.ensureVisible(done);
    await tester.tap(done);
    await tester.pumpAndSettle();
    expect(find.text('q'), findsNothing);
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(find.text('Save Job Board'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Material share preview uses clear quantities without statuses',
      (tester) async {
    const printing = MethodChannel('net.nfet.printing');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        printing,
        (call) async =>
            call.method == 'printingInfo' ? {'canRaster': false} : null);
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(printing, null));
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
    expect(preview.data, contains('(60 FT) 1" EMT'));
    expect(preview.data, contains('(12) 1" RIGID THREADLESS COUPLINGS'));
    expect(preview.data, isNot(contains('NEEDED')));
    expect(preview.data, isNot(contains('PURCHASED')));
    expect(preview.data, startsWith('JOB MATERIALS\n'));
    expect(
        preview.data, contains('(100 FT) #12 AWG THHN WIRE (BLACK, STRANDED)'));
    for (final label in [
      'Riverside Renovation',
      'PIPE & WIRE',
      'UNASSIGNED MATERIALS',
      'LIGHTING ROUGH-IN',
      'East corridor'
    ]) {
      expect(preview.data, isNot(contains(label.toUpperCase())));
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

  test('Plain text uses parenthesized quantities and one line per item', () {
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
    final lines =
        text.split('\n').skip(3).where((line) => line.isNotEmpty).toList();
    expect(text, contains('EMT CONNECTORS\n\n(1250 FT)'));
    expect(lines, [
      '(6) 1" EMT CONNECTORS',
      '(1250 FT) #12 AWG THHN WIRE (BLACK STRANDED CONDUCTOR)',
      '(12) 2" RIGID THREADLESS THREE-PIECE CONNECTORS',
    ]);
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

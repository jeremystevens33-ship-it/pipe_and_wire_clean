import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/crew_changes.dart';
import 'package:pipe_and_wire_clean/crew_packet.dart';
import 'package:pipe_and_wire_clean/crew_sharing_screen.dart';
import 'package:pipe_and_wire_clean/job_board_screen.dart';

Map<String, dynamic> copy(Map<String, dynamic> value) =>
    Map<String, dynamic>.from(jsonDecode(jsonEncode(value)));

Map<String, dynamic> initialBoard() => {
      'tasks': [
        {
          'id': 'task-1',
          'title': 'Lighting',
          'location': 'Level 1',
          'worker': '',
          'status': 'Not started',
          'materials': <dynamic>[]
        },
      ],
      'daily': <dynamic>[],
      'generalMaterials': <dynamic>[],
      'inventory': [
        {'balance': 25}
      ],
      'materialButtons': <dynamic>[],
      'locations': ['Level 1'],
    };

class ImportHarness {
  Map<String, dynamic> board = initialBoard();
  int applications = 0;
  Future<void> mount(WidgetTester tester, CrewPacket packet) async {
    SharedPreferences.setMockInitialValues({
      'pipe_wire_crew_v1': jsonEncode({
        'name': 'Receiver',
        'job': 'VA parking structure',
        'profileId': 'receiver',
        'foreman': true,
        'roster': [],
        'reports': [],
        'applied': [],
      }),
    });
    tester.view.physicalSize = const Size(500, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
      Future<void> open(bool incoming) async {
        await Navigator.push<void>(
            context,
            MaterialPageRoute(
                builder: (_) => CrewSharingScreen(
                      initialAction: incoming ? 'open' : null,
                      initialFileContents: incoming ? packet.encode() : null,
                      initialForeman: true,
                      getBoard: () async => copy(board),
                      applyBoard: (value) async {
                        applications++;
                        board = copy(value);
                      },
                      restoreBoard: () async {},
                      addWorkers: () async {},
                      removeWorker: () async {},
                    )));
      }

      return Scaffold(
          body: Column(children: [
        TextButton(
            onPressed: () => open(true),
            child: const Text('Incoming attachment')),
        TextButton(
            onPressed: () => open(false), child: const Text('Open Foreman')),
      ]));
    })));
    await tester.tap(find.text('Incoming attachment'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> reports(WidgetTester tester) async {
    await tester.tap(find.text('Open Foreman'));
    await tester.pumpAndSettle();
    final sharing = find.text('SHARING & FILES (1)');
    expect(find.text('RECEIVED REPORTS (1)'), findsNothing);
    await tester.ensureVisible(sharing);
    await tester.tap(sharing);
    await tester.pumpAndSettle();
    final reports = find.text('RECEIVED REPORTS (1)');
    await tester.ensureVisible(reports);
    await tester.tap(reports);
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('Incoming job can preserve pending local work and import safely',
      (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final emptyBoard = <String, dynamic>{
      'tasks': [],
      'daily': [],
      'inventory': [],
      'generalMaterials': [],
      'materialButtons': [],
      'locations': [],
      'compactTasks': true,
    };
    final localBoard = {
      ...emptyBoard,
      'tasks': [
        BoardTask(id: 'local', title: 'Old demo task', worker: 'Priscilla')
            .toJson()
      ],
    };
    final pending = boardChanges(emptyBoard, localBoard);
    SharedPreferences.setMockInitialValues({
      'job_board_v1': jsonEncode(localBoard),
      'job_board_current_name_v1': 'Office Renovation',
      crewChangesKey: jsonEncode({'baseline': localBoard, 'changes': pending}),
      'pipe_wire_crew_v1': jsonEncode({
        'name': 'Priscilla',
        'job': 'Office Renovation',
        'profileId': 'p',
        'foreman': false,
        'roster': [
          {'id': 'p', 'name': 'Priscilla', 'phone': ''}
        ],
        'reports': [],
        'applied': [],
      }),
    });
    final packet = CrewPacket(
        kind: 'job_update',
        sender: 'Jeremy',
        job: 'Office Renovation',
        payload: {
          ...emptyBoard,
          'tasks': [
            BoardTask(id: 'new', title: 'New assignment', worker: 'Priscilla')
                .toJson()
          ],
          'crewRoster': [
            {'id': 'p', 'name': 'Priscilla', 'phone': ''}
          ],
        });
    const channel = MethodChannel('pipe_and_wire/share');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async => call.method == 'openFile' ? packet.encode() : null);
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(const MaterialApp(home: JobBoardScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('4. Sharing & files'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('OPEN PIPE & WIRE FILE'));
    await tester.tap(find.text('OPEN PIPE & WIRE FILE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Replace board'));
    await tester.pumpAndSettle();
    expect(find.text('Pending local changes'), findsOneWidget);
    await tester.tap(find.text('Save local copy & import'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    final archived = jsonDecode(prefs.getString('job_board_saved_jobs_v1')!)[
        'Office Renovation (Local copy)'];
    expect(archived['board']['tasks'][0]['title'], 'Old demo task');
    expect(jsonDecode(archived['changes'])['changes'], pending);
    expect(jsonDecode(archived['crew'])['localBackupOf'], 'Office Renovation');
    expect(jsonDecode(prefs.getString(crewChangesKey)!)['changes'], isEmpty);
    expect(jsonDecode(prefs.getString('job_board_v1')!)['tasks'][0]['title'],
        'New assignment');
    expect(prefs.getString('job_board_current_name_v1'), 'Office Renovation');
    await tester.scrollUntilVisible(
        find.text('PRISCILLA • OFFICE RENOVATION'), -200,
        scrollable: find.byType(Scrollable).first);
    final assignments = find.text('1. My assignments');
    await tester.ensureVisible(assignments);
    await tester.tap(assignments);
    await tester.pumpAndSettle();
    expect(find.text('New assignment'), findsOneWidget);
    expect(find.text('Old demo task'), findsNothing);
  });

  testWidgets('Share Job Board names updates and advances after confirmation',
      (tester) async {
    tester.view.physicalSize = const Size(500, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'pipe_wire_crew_v1': jsonEncode({
        'name': 'Jeremy',
        'job': 'VA',
        'profileId': 'j',
        'foreman': true,
        'roster': [],
        'reports': [],
        'applied': []
      }),
    });
    final filenames = <String>[];
    const channel = MethodChannel('pipe_and_wire/share');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      if (call.method == 'shareFile')
        filenames.add(call.arguments['filename'] as String);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: CrewSharingScreen(
      inlineSharing: true,
      initialForeman: true,
      getBoard: () async => initialBoard(),
      applyBoard: (_) async {},
      restoreBoard: () async {},
      addWorkers: () async {},
      removeWorker: () async {},
    ))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SEND UPDATE'));
    await tester.pumpAndSettle();
    expect(find.text('VA - Update 1'), findsOneWidget);
    await tester.enterText(
        find.byType(TextFormField).first, 'VA - Crew update 1');
    await tester.tap(find.text('Choose recipient'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(filenames.single, 'VA-Crew-update-1.pw');
    await tester.tap(find.text('Mark shared'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SEND UPDATE'));
    await tester.pumpAndSettle();
    expect(find.text('VA - Update 2'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 350));
    final prefs = await SharedPreferences.getInstance();
    expect(
        jsonDecode(prefs.getString('pipe_wire_crew_v1')!)['lastUpdateNumber'],
        1);
  });

  for (final localName in ['Priscilla', 'Priscilla Santana']) {
    testWidgets('Received Office Renovation assignments appear for $localName',
        (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({
        'pipe_wire_crew_v1': jsonEncode({
          'name': localName,
          'job': 'Old job',
          'profileId': 'old-local-id',
          'foreman': false,
          'roster': [],
          'reports': [],
          'applied': [],
        }),
      });
      final file = CrewPacket(
          kind: 'job_update',
          sender: 'Jeremy',
          job: 'Office Renovation',
          title: 'Office Renovation - Update 2',
          payload: {
            'tasks': [
              BoardTask(
                      id: 'p1',
                      title: 'Continue wire pull',
                      worker: 'Garrett, Priscilla')
                  .toJson(),
              BoardTask(
                      id: 'p2', title: 'Blue phone bolts', worker: 'Priscilla')
                  .toJson(),
              BoardTask(id: 'g1', title: 'Install boxes', worker: 'Garrett')
                  .toJson(),
            ],
            'daily': [],
            'inventory': [],
            'generalMaterials': [],
            'materialButtons': [],
            'locations': [],
            'crewRoster': [
              {'id': 'p', 'name': 'Priscilla', 'phone': ''},
              {'id': 'g', 'name': 'Garrett', 'phone': ''},
            ],
          });
      const channel = MethodChannel('pipe_and_wire/share');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
          (call) async => call.method == 'openFile' ? file.encode() : null);
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(const MaterialApp(home: JobBoardScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('4. Sharing & files'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('OPEN PIPE & WIRE FILE'));
      await tester.tap(find.text('OPEN PIPE & WIRE FILE'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Priscilla: 2 assignments'), findsOneWidget);
      await tester.tap(find.text('Replace board'));
      await tester.pumpAndSettle();
      if (localName != 'Priscilla') {
        await tester.tap(find.text('Priscilla — 2 assignments'));
        await tester.pumpAndSettle();
      }
      final prefs = await SharedPreferences.getInstance();
      final crew = jsonDecode(prefs.getString('pipe_wire_crew_v1')!);
      expect(crew['profileId'], 'p');
      expect(crew['name'], 'Priscilla');
      expect(crew['job'], 'Office Renovation');
      expect(
          jsonDecode(prefs.getString('job_board_v1')!)['tasks'], hasLength(3));
      await tester.scrollUntilVisible(
          find.text('PRISCILLA • OFFICE RENOVATION'), -200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('PRISCILLA • OFFICE RENOVATION'), findsOneWidget);
      final assignments = find.text('1. My assignments');
      await tester.ensureVisible(assignments);
      await tester.tap(assignments);
      await tester.pumpAndSettle();
      expect(find.text('Continue wire pull'), findsOneWidget);
      expect(find.text('Blue phone bolts'), findsOneWidget);
      expect(find.text('Install boxes'), findsNothing);
    });
  }

  testWidgets('A report for another job is not saved on the current job',
      (tester) async {
    final harness = ImportHarness();
    await harness.mount(
        tester,
        CrewPacket(
            kind: 'report',
            sender: 'Worker',
            job: 'Malibu High School',
            payload: {'message': 'Different job'}));
    expect(find.textContaining('Open that job before importing it'),
        findsOneWidget);
    expect(find.text('Save report'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(
        jsonDecode(prefs.getString('pipe_wire_crew_v1')!)['reports'], isEmpty);
  });
  testWidgets(
      'Worker sends the compacted report attachment; foreman can apply it',
      (tester) async {
    final before = initialBoard();
    final after = initialBoard();
    after['tasks'][0]['status'] = 'Completed';
    after['tasks'][0]['materials'] = [
      {
        'name': 'Connector',
        'quantity': '25',
        'unit': 'each',
        'size': '1"',
        'state': 'Needed'
      }
    ];
    SharedPreferences.setMockInitialValues({
      'pipe_wire_crew_v1': jsonEncode({
        'name': 'Worker',
        'job': 'VA parking structure',
        'profileId': 'worker',
        'foreman': false,
        'roster': [],
        'reports': [],
        'applied': []
      }),
      crewChangesKey: jsonEncode(
          {'baseline': after, 'changes': boardChanges(before, after)}),
    });
    CrewPacket? sent;
    const channel = MethodChannel('pipe_and_wire/share');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      expect(call.method, 'shareFile');
      sent = CrewPacket.decode(call.arguments['text'] as String);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(MaterialApp(
        home: CrewSharingScreen(
            initialForeman: false,
            initialAction: 'send',
            getBoard: () async => after,
            applyBoard: (_) async {},
            restoreBoard: () async {},
            addWorkers: () async {},
            removeWorker: () async {})));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('2 changes ready to send'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Share PW file'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(sent, isNotNull);
    final result = applyCrewChanges(before, sent!.payload['changes']);
    expect(result['tasks'][0]['status'], 'Completed');
    expect(result['tasks'][0]['materials'][0]['quantity'], '25');
    await tester.tap(find.text('Mark shared'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(jsonDecode(prefs.getString(crewChangesKey)!)['changes'], isEmpty);
  });
  testWidgets(
      'attachment report saves first, then explicitly applies changes without changing inventory',
      (tester) async {
    final harness = ImportHarness();
    final updated = initialBoard();
    updated['tasks'][0]['status'] = 'Completed';
    final packet = CrewPacket(
        kind: 'report',
        sender: 'Jeremy',
        job: 'VA parking structure',
        payload: {
          'message': 'Lighting complete',
          'changes': boardChanges(initialBoard(), updated),
        });
    await harness.mount(tester, packet);
    expect(find.text('Import Crew Report?'), findsOneWidget);
    expect(
        find.textContaining('Job Board → Sharing & Files → Received Reports'),
        findsOneWidget);
    await tester.tap(find.text('Save report'));
    await tester.pumpAndSettle();
    expect(find.text('Incoming attachment'), findsOneWidget);
    expect(harness.applications, 0);
    expect(harness.board['tasks'][0]['status'], 'Not started');
    final prefs = await SharedPreferences.getInstance();
    expect(jsonDecode(prefs.getString('pipe_wire_crew_v1')!)['reports'],
        hasLength(1));
    await harness.reports(tester);
    final apply = find.text('APPLY CHANGES');
    await tester.ensureVisible(apply);
    await tester.tap(apply);
    await tester.pumpAndSettle();
    expect(find.text('Apply worker changes?'), findsOneWidget);
    expect(harness.applications, 0);
    await tester.tap(find.text('Apply changes'));
    await tester.pumpAndSettle();
    expect(harness.applications, 1);
    expect(harness.board['tasks'][0]['status'], 'Completed');
    expect(harness.board['inventory'][0]['balance'], 25);
    expect(find.text('CHANGES APPLIED'), findsNothing);
    expect(
        jsonDecode(prefs.getString('pipe_wire_crew_v1')!)['reports'], isEmpty);
    expect(jsonDecode(prefs.getString('pipe_wire_crew_v1')!)['applied'],
        contains(packet.id));
    expect(tester.takeException(), isNull);
  });

  testWidgets('message-only report is saved with no Apply Changes action',
      (tester) async {
    final harness = ImportHarness();
    await harness.mount(
        tester,
        CrewPacket(
            kind: 'report',
            sender: 'Jeremy',
            job: 'VA parking structure',
            payload: {'message': 'Fixtures arrive tomorrow'}));
    expect(find.textContaining('No Apply Changes step is needed.'),
        findsOneWidget);
    await tester.tap(find.text('Save report'));
    await tester.pumpAndSettle();
    await harness.reports(tester);
    expect(find.text('Fixtures arrive tomorrow'), findsOneWidget);
    expect(find.text('APPLY CHANGES'), findsNothing);
    expect(harness.applications, 0);
    expect(harness.board, initialBoard());
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Job Update replaces board and roster after confirmation without a second Apply',
      (tester) async {
    final harness = ImportHarness();
    final replacement = initialBoard();
    replacement['tasks'][0]['title'] = 'Received task';
    replacement['inventory'][0]['balance'] = 40;
    replacement['crewRoster'] = [
      {'id': 'jeremy', 'name': 'Jeremy', 'phone': ''}
    ];
    await harness.mount(
        tester,
        CrewPacket(
            kind: 'job_update',
            sender: 'Jeremy',
            job: 'VA parking structure',
            payload: replacement));
    expect(find.text('Replace current Job Board?'), findsOneWidget);
    expect(harness.applications, 0);
    await tester.tap(find.text('Replace board'));
    await tester.pumpAndSettle();
    expect(harness.applications, 1);
    expect(harness.board['tasks'][0]['title'], 'Received task');
    expect(harness.board['inventory'][0]['balance'], 40);
    expect(find.text('Incoming attachment'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    final crew = jsonDecode(prefs.getString('pipe_wire_crew_v1')!);
    expect(crew['roster'].single['name'], 'Jeremy');
    expect(crew['reports'], isEmpty);
    expect(tester.takeException(), isNull);
  });
}

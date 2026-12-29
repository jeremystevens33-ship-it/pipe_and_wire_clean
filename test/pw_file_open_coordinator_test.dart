import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/pw_file_open_coordinator.dart';
import 'package:pipe_and_wire_clean/box_layout_file.dart';
import 'package:pipe_and_wire_clean/box_layout_mode.dart';
import 'package:pipe_and_wire_clean/rack_project_file.dart';
import 'package:pipe_and_wire_clean/rack_branches.dart';
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/crew_packet.dart';
import 'package:pipe_and_wire_clean/job_board_screen.dart';
import 'box_layout_file_test.dart' show fixture;

void main() {
  testWidgets(
      'Second job attachment arrives while the first Job Board stays open',
      (t) async {
    SharedPreferences.setMockInitialValues({
      'pipe_wire_crew_v1': jsonEncode({
        'name': 'Priscilla',
        'job': 'Office Renovation',
        'profileId': 'p',
        'foreman': false,
        'roster': [],
        'reports': [],
        'applied': [],
      }),
    });
    Map<String, String> update(String title, int number) {
      final packet = CrewPacket(
          kind: 'job_update',
          sender: 'Jeremy',
          job: 'Office Renovation',
          title: 'Office Renovation - Update $number',
          payload: {
            'tasks': [
              BoardTask(id: 'task', title: title, worker: 'Priscilla').toJson()
            ],
            'daily': [],
            'inventory': [],
            'generalMaterials': [],
            'materialButtons': [],
            'locations': [],
            'crewRoster': [
              {'id': 'p', 'name': 'Priscilla', 'phone': ''}
            ],
          });
      return {'filename': packet.filename, 'contents': packet.encode()};
    }

    final queue = [update('First assignment', 1)];
    const channel = MethodChannel('pipe_and_wire/share');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async => call.method == 'takeIncomingFile' && queue.isNotEmpty
            ? queue.removeAt(0)
            : null);
    addTearDown(() => t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    final key = GlobalKey<NavigatorState>();
    final opener = PwFileOpenCoordinator(key);
    await t.pumpWidget(MaterialApp(
        navigatorKey: key, home: const Scaffold(body: Text('Home'))));
    final first = opener.start();
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.text('Replace board'));
    await t.pumpAndSettle();
    await first;
    expect(find.byType(JobBoardScreen), findsOneWidget);
    expect(key.currentState!.canPop(), isTrue);
    await t.tap(find.text('1. My assignments'));
    await t.pumpAndSettle();
    expect(find.text('First assignment'), findsOneWidget);
    queue.add(update('Updated assignment', 2));
    final second = opener.drain();
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Office Renovation - Update 2'), findsOneWidget);
    await t.tap(find.text('Replace board'));
    await t.pumpAndSettle();
    await second;
    expect(find.byType(JobBoardScreen), findsOneWidget);
    await t.tap(find.text('1. My assignments'));
    await t.pumpAndSettle();
    expect(find.text('Updated assignment'), findsOneWidget);
    expect(find.text('First assignment'), findsNothing);
    opener.dispose();
    key.currentState!.pop();
    await t.pumpAndSettle();
  });

  testWidgets('Incoming job file updates the currently open Job Board',
      (t) async {
    SharedPreferences.setMockInitialValues({
      'pipe_wire_crew_v1': jsonEncode({
        'name': 'Priscilla',
        'job': 'Office Renovation',
        'profileId': 'p',
        'foreman': false,
        'roster': [],
        'reports': [],
        'applied': []
      }),
    });
    final file = CrewPacket(
        kind: 'job_update',
        sender: 'Jeremy',
        job: 'Office Renovation',
        title: 'Office Renovation - Update 2',
        payload: {
          'tasks': [
            BoardTask(id: 'p1', title: 'New assignment', worker: 'Priscilla')
                .toJson()
          ],
          'daily': [],
          'inventory': [],
          'generalMaterials': [],
          'materialButtons': [],
          'locations': [],
          'crewRoster': [
            {'id': 'p', 'name': 'Priscilla', 'phone': ''}
          ],
        });
    final queue = [
      {'contents': file.encode(), 'filename': file.filename}
    ];
    const channel = MethodChannel('pipe_and_wire/share');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async => call.method == 'takeIncomingFile' && queue.isNotEmpty
            ? queue.removeAt(0)
            : null);
    addTearDown(() => t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    final key = GlobalKey<NavigatorState>();
    final opener = PwFileOpenCoordinator(key);
    await t.pumpWidget(
        MaterialApp(navigatorKey: key, home: const JobBoardScreen()));
    await t.pumpAndSettle();
    final opening = opener.start();
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.text('Replace board'));
    await t.pumpAndSettle();
    await opening;
    expect(find.byType(JobBoardScreen), findsOneWidget);
    expect(key.currentState!.canPop(), isFalse);
    await t.tap(find.text('1. My assignments'));
    await t.pumpAndSettle();
    expect(find.text('New assignment'), findsOneWidget);
    opener.dispose();
  });

  testWidgets('shared Box results retain normal Home and Reset controls',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    const boxView = MethodChannel('pipe_and_wire/box_view');
    t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(boxView, (_) async => null);
    addTearDown(() => t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(boxView, null));
    final queue = [
      {
        'filename': 'box-layout.pw',
        'contents': BoxLayoutFile.create(fixture()).encode()
      }
    ];
    const channel = MethodChannel('pipe_and_wire/share');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async => call.method == 'takeIncomingFile' && queue.isNotEmpty
            ? queue.removeAt(0)
            : null);
    addTearDown(() => t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    final key = GlobalKey<NavigatorState>();
    final opener = PwFileOpenCoordinator(key);
    await t.pumpWidget(MaterialApp(
        navigatorKey: key, home: const Scaffold(body: Text('Opening screen'))));
    final opening = opener.start();
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Open as new layout'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('box-results-done')), findsOneWidget);
    expect(find.byIcon(Icons.home).hitTestable(), findsOneWidget);
    expect(find.byIcon(Icons.refresh).hitTestable(), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsNothing);
    key.currentState!.pop();
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await opening;
    opener.dispose();
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('delivery during the final empty poll is not lost', (t) async {
    final key = GlobalKey<NavigatorState>();
    final opener = PwFileOpenCoordinator(key);
    const channel = MethodChannel('pipe_and_wire/share');
    var polls = 0;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      if (call.method != 'takeIncomingFile') return null;
      polls++;
      if (polls == 1) {
        // Native delivery notification can race with an already-pending empty
        // response. It must request another poll rather than silently returning.
        await opener.drain();
        return null;
      }
      if (polls == 2) return {'filename': 'received.pw', 'contents': 'invalid'};
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    await t.pumpWidget(MaterialApp(
        navigatorKey: key, home: const Scaffold(body: Text('Existing work'))));
    final opening = opener.start();
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Could not open PW file'), findsOneWidget);
    await t.tap(find.text('OK'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await opening;
    expect(polls, 3);
    expect(find.text('Existing work'), findsOneWidget);
    opener.dispose();
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'file queued before startup opens Box Layout confirmation without a picker',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    const boxView = MethodChannel('pipe_and_wire/box_view');
    t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(boxView, (_) async => null);
    addTearDown(() => t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(boxView, null));
    final queue = [
      <String, dynamic>{
        'filename': 'box-layout.pw',
        'contents': BoxLayoutFile.create(fixture()).encode()
      }
    ];
    final calls = <String>[];
    const channel = MethodChannel('pipe_and_wire/share');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      calls.add(call.method);
      return call.method == 'takeIncomingFile' && queue.isNotEmpty
          ? queue.removeAt(0)
          : null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    final key = GlobalKey<NavigatorState>();
    final opener = PwFileOpenCoordinator(key);
    await t.pumpWidget(MaterialApp(
        navigatorKey: key,
        home: const Scaffold(body: Text('Existing screen'))));
    final opening = opener.start();
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(BoxLayoutModeScreen), findsOneWidget);
    expect(find.text('Open shared box layout?'), findsOneWidget);
    expect(calls, isNot(contains('openFile')));
    await t.tap(find.text('Cancel'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(
        (await SharedPreferences.getInstance())
            .getString('box_layout_memory_v1'),
        isNull);
    key.currentState!.pop();
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await opening;
    expect(find.text('Existing screen'), findsOneWidget);
    opener.dispose();
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'warm file delivery validates a rack and preserves current screen on cancel',
      (t) async {
    final rack = RackState()..addStraightSegment(120);
    addTearDown(rack.dispose);
    final project = RackProjectFile.create(
        'Test Rack',
        RackBranches(RackBranch(
            name: 'Main',
            rack: rack,
            spacing: 2,
            centerToCenter: true,
            conduitType: 'EMT',
            benders: {},
            strutLength: 12)));
    final queue = <Map<String, dynamic>>[];
    const channel = MethodChannel('pipe_and_wire/share');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel, (call) async => queue.isEmpty ? null : queue.removeAt(0));
    addTearDown(() => t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    final key = GlobalKey<NavigatorState>();
    final opener = PwFileOpenCoordinator(key);
    await t.pumpWidget(MaterialApp(
        navigatorKey: key, home: const Scaffold(body: Text('Current work'))));
    await opener.start();
    queue.add({'contents': project.contents, 'filename': project.filename});
    final opening = opener.drain();
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Open shared rack?'), findsOneWidget);
    expect(find.text('Test Rack'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await opening;
    expect(find.text('Current work'), findsOneWidget);
    opener.dispose();
    expect(t.takeException(), isNull);
  });

  for (final firstKind in ['rack', 'box']) {
    testWidgets('show the next rack while the shared $firstKind stays open',
        (t) async {
      SharedPreferences.setMockInitialValues({});
      final rack = RackState()..addStraightSegment(120);
      addTearDown(rack.dispose);
      final workspace = RackBranches(RackBranch(
          name: 'Main',
          rack: rack,
          spacing: 2,
          centerToCenter: true,
          conduitType: 'EMT',
          benders: {},
          strutLength: 12));
      Map<String, String> attachment(String name) {
        final file = RackProjectFile.create(name, workspace);
        return {'filename': file.filename, 'contents': file.contents};
      }

      final queue = [
        if (firstKind == 'box')
          {'filename': 'layout.pw', 'contents': BoxLayoutFile.create(fixture()).encode()}
        else
          attachment('First rack'),
      ];
      const channel = MethodChannel('pipe_and_wire/share');
      final messenger = t.binding.defaultBinaryMessenger;
      const boxView = MethodChannel('pipe_and_wire/box_view');
      messenger.setMockMethodCallHandler(boxView, (_) async => null);
      addTearDown(() => messenger.setMockMethodCallHandler(boxView, null));
      messenger.setMockMethodCallHandler(channel, (call) async =>
          call.method == 'takeIncomingFile' && queue.isNotEmpty
              ? queue.removeAt(0)
              : null);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final key = GlobalKey<NavigatorState>();
      final opener = PwFileOpenCoordinator(key);
      addTearDown(opener.dispose);
      await t.pumpWidget(MaterialApp(navigatorKey: key, home: const Scaffold()));
      final startup = opener.start();
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
      final confirm = firstKind == 'box' ? 'Open as new layout' : 'Open Rack';
      await t.tap(find.text(confirm));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
      final editor = firstKind == 'box'
          ? find.byKey(const ValueKey('box-results-done'))
          : find.text('First rack');
      expect(editor, findsOneWidget);

      queue.add(attachment('Rack Attack'));
      final resumed = opener.drain();
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Open shared rack?'), findsOneWidget);
      expect(find.text('Rack Attack'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(editor, findsOneWidget);
      key.currentState!.pop();
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await startup;
      await resumed;
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('invalid external files show an error without opening an editor',
      (t) async {
    final queue = [
      <String, dynamic>{
        'contents': jsonEncode({'format': 'pipe-and-wire', 'kind': 'unknown'})
      }
    ];
    const channel = MethodChannel('pipe_and_wire/share');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel, (call) async => queue.isEmpty ? null : queue.removeAt(0));
    addTearDown(() => t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    final key = GlobalKey<NavigatorState>();
    final opener = PwFileOpenCoordinator(key);
    await t.pumpWidget(MaterialApp(
        navigatorKey: key, home: const Scaffold(body: Text('Current work'))));
    final opening = opener.start();
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Could not open PW file'), findsOneWidget);
    await t.tap(find.text('OK'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await opening;
    expect(find.text('Current work'), findsOneWidget);
    expect(find.byType(BoxLayoutModeScreen), findsNothing);
    opener.dispose();
    expect(t.takeException(), isNull);
  });
}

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
import 'box_layout_file_test.dart' show fixture;

void main() {
  testWidgets(
      'file queued before startup opens Box Layout confirmation without a picker',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    const boxView = MethodChannel('pipe_and_wire/box_view');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(boxView, (_) async => null);
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(boxView, null));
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

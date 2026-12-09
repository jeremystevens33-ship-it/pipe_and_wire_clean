import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as b;
import 'package:pipe_and_wire_clean/crew_sharing_screen.dart';
import 'package:pipe_and_wire_clean/rack_branches.dart';
import 'package:pipe_and_wire_clean/rack_builder_11.dart';
import 'package:pipe_and_wire_clean/rack_project_file.dart';
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/keypad_6.dart' show AlphaInputKeypad;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _shareChannel = MethodChannel('pipe_and_wire/share');

RackBranch _branch(RackState rack) => RackBranch(
    name: 'Main Rack',
    rack: rack,
    spacing: 2,
    centerToCenter: true,
    conduitType: 'EMT',
    benders: {},
    strutLength: 14);

const _presentation = {
  'view': 'parallel90',
  'style': 'Parallel',
  'kickDirection': 'left',
  'kickVertical': 'up',
  'enteredSpacing': '2"',
  'spacingMode': 'Center to center',
};

void main() {
  test(
      'Rack files restore branch identity, floor and support references, and panel cuts',
      () async {
    SharedPreferences.setMockInitialValues({});
    final rack = RackState()
      ..setPipeProgressionOffsets([0, 2, 4], sizes: ['2"', '2"', '2"'])
      ..setFloorReference(144, fromBox: false, strutToTop: false)
      ..setFloorReference(72, fromBox: true)
      ..addStraightSegment(120, multiplier: 3)
      ..addPlannedSupport(24, label: 'First strut');
    final workspace = RackBranches(_branch(rack));
    final bender = b.benderDatabase.firstWhere((bender) =>
        bender.brand == b.greenlee555ClassicBrand &&
        bender.conduitSize == '2.0' &&
        bender.conduitType == b.ConduitType.emt);
    final branch = workspace.split(
        from: 0,
        name: 'Panel Rack',
        selected: [2],
        spacing: 2,
        centerToCenter: true,
        conduitType: 'EMT',
        benders: {'EMT_2.0': bender},
        strutLength: 12);
    addTearDown(rack.dispose);
    addTearDown(branch.rack.dispose);
    rack.addStraightSegment(48, multiplier: 2);
    branch.rack
      ..setParallel90Direction('down')
      ..setStubLength(60)
      ..setLegLength(92.375)
      ..setParallel90BenderData(
          gain: bender.gain,
          takeup: bender.deduct,
          clr: bender.clr,
          pipeOD: 2.197);
    final cuts = branch.rack.planPanelDrop90(null)!;
    final result = branch.rack.captureResult({
      ..._presentation,
      'panelEntryAboveFloor': '72',
      'wall90InsidePipe': '0'
    }, panelBentDrop: cuts.bentDrop, panelStraightCuts: cuts.straightCuts);
    branch.rack
      ..addBendSegment('Panel 90', 90, branch.rack.current.ol,
          direction: 'down', stub: 60, leg: 92.375, savedResult: result)
      ..addPlannedSupport(211, label: 'Panel strut');
    workspace.active = 1;
    final packet = RackProjectFile.create('East wall', workspace,
        expandedStages: {branch.rack.runSequence.last.id});
    expect(packet.filename, 'east-wall.pw');
    await RackProjectStore.save(packet);

    final restoredFile = (await RackProjectStore.load()).single;
    final restored = restoredFile.restore();
    expect(restored.projectName, 'East wall');
    for (final branch in restored.branches) {
      addTearDown(branch.rack.dispose);
    }
    expect(restored.active, 1);
    final main = restored.branches.first.rack;
    final panelBranch = restored.branches.last;
    final panel = panelBranch.rack;
    final sharedId = main.runSequence.first.id;
    expect(panel.runSequence.first.id, sharedId);
    expect(panel.isSharedStage(sharedId), isTrue);
    expect(panel.isSharedSupport(24), isTrue);
    expect(panel.getSupportLabel(24), 'First strut');
    expect(panel.getSupportLabel(211), 'Panel strut');
    expect(panel.startingRackAboveFloor, 144);
    expect(panel.floorStrutToTop, isFalse);
    expect(panel.startingBoxAboveFloor, 72);
    expect(panelBranch.benders.values.single.clr, bender.clr);
    expect(panel.allConduits.single.id, panel.runSequence.last.pipeIds!.single);
    expect(panel.runSequence.last.savedResult!.toJson(), result.toJson());
    expect(restoredFile.expandedStageIds(panel), {panel.runSequence.last.id});
    expect(restored.materials.sticks, workspace.materials.sticks);
    expect(restored.materials.couplings, workspace.materials.couplings);
    panel.moveSupport(panel.supportPositions.indexOf(211), 209);
    expect(branch.rack.supportPositions, contains(211));
    expect(panel.supportPositions, contains(209));
  });

  test('Invalid rack files are rejected before opening an editor', () {
    expect(() => RackProjectFile.decode('{"kind":"report"}'),
        throwsFormatException);
    final rack = RackState()..addStraightSegment(120);
    addTearDown(rack.dispose);
    final file = RackProjectFile.create('Test', RackBranches(_branch(rack)));
    final envelope = jsonDecode(file.contents) as Map;
    envelope['payload']['activeRack'] = 3;
    expect(() => RackProjectFile.decode(jsonEncode(envelope)).restore(),
        throwsFormatException);
    envelope['version'] = 2;
    expect(() => RackProjectFile.decode(jsonEncode(envelope)),
        throwsFormatException);
  });

  testWidgets('The Hub saves, recalls, and shares an editable rack file',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final rack = RackState()..addStraightSegment(120);
    addTearDown(rack.dispose);
    MethodCall? share;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_shareChannel, (call) async {
      share = call;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_shareChannel, null));
    await tester.pumpWidget(MaterialApp(
        home: ChangeNotifierProvider.value(
      value: rack,
      child: RackBuilderScreen(branch: _branch(rack)),
    )));
    await tester.pump();
    Future<void> tapText(String label) async {
      await tester.ensureVisible(find.text(label).last);
      await tester.tap(find.text(label).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }

    await tapText('H');
    expect(find.byKey(const ValueKey('rack-hub-cut-footage')), findsOneWidget);
    expect(find.textContaining('Cut footage:'), findsOneWidget);
    final files = find.byKey(const ValueKey('rack-hub-files'));
    final expand = find.byKey(const ValueKey('rack-hub-expand'));
    expect(tester.getSize(files), tester.getSize(expand));
    await tapText('Rack Files');
    expect(find.textContaining('this app’s Rack Files'), findsOneWidget);
    expect(find.text('Open Rack File'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    await tapText('Save Rack');
    expect(find.byType(TextFormField), findsNothing);
    final keypad =
        tester.widget<AlphaInputKeypad>(find.byType(AlphaInputKeypad));
    for (final key in 'PANEL FEEDER'.split('')) {
      keypad.onTap(key == ' ' ? 'SPACE' : key);
    }
    await tester.pump();
    await tapText('Continue');
    expect((await RackProjectStore.load()).single.name, 'PANEL FEEDER');
    await tapText('Rack Files');
    await tapText('Open Saved Rack');
    await tapText('PANEL FEEDER');
    expect(find.byTooltip('Close reopened rack'), findsOneWidget);
    expect(find.text('PANEL FEEDER'), findsOneWidget);
    expect(find.text('Expand Rack View'), findsOneWidget);
    await tapText('Rack Files');
    await tapText('Share Rack File');
    expect(find.text('Name this rack'), findsNothing);
    expect(share?.method, 'shareFile');
    final packet = RackProjectFile.decode(share!.arguments['text'] as String);
    expect(packet.name, 'PANEL FEEDER');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('Job Board Open File routes a rack without applying a board',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final rack = RackState()..addStraightSegment(120);
    addTearDown(rack.dispose);
    final file =
        RackProjectFile.create('Received rack', RackBranches(_branch(rack)));
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_shareChannel,
        (call) async => call.method == 'openFile' ? file.contents : null);
    addTearDown(() => messenger.setMockMethodCallHandler(_shareChannel, null));
    var applied = false;
    await tester.pumpWidget(MaterialApp(
        home: CrewSharingScreen(
      initialAction: 'open',
      getBoard: () async => {'tasks': []},
      applyBoard: (_) async {
        applied = true;
      },
      restoreBoard: () async {},
      addWorkers: () async {},
      removeWorker: () async {},
    )));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Open shared rack?'), findsOneWidget);
    await tester.tap(find.text('Open Rack'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Received rack'), findsOneWidget);
    expect(find.text('Expand Rack View'), findsOneWidget);
    expect(applied, isFalse);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });
}

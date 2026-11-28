import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/pipe_and_box_fill.dart';
import 'package:pipe_and_wire_clean/pipe_fill_file.dart';
import 'package:pipe_and_wire_clean/pipe_fill_report.dart';
import 'package:pipe_and_wire_clean/pw_file_button.dart';
import 'package:pipe_and_wire_clean/pw_report.dart';
import 'package:pipe_and_wire_clean/box_interior_view.dart';
import 'package:pipe_and_wire_clean/box_device.dart';
import 'package:pipe_and_wire_clean/rack_report.dart';
import 'package:pipe_and_wire_clean/rack_branches.dart';
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/rack_builder_11.dart';
import 'package:provider/provider.dart';
import 'package:pipe_and_wire_clean/wire_data.dart';

Map<String, dynamic> inventory() => {
      'pipes': [
        for (var p = 1; p <= 2; p++)
          {
            'id': 'pipe$p',
            'size': '1',
            'type': 'emt',
            'pull': 'straight',
            'side': p == 1 ? 'left' : 'right',
            'wires': [
              for (final role in ['H1', 'H2', 'N1', 'N2', 'G1'])
                {
                  'id': 'p$p$role',
                  'size': '12 AWG',
                  'insulation': 'THHN',
                  'material': 'copper',
                  'role': role.substring(0, 1),
                  'cc': role.startsWith('H'),
                  'use': role == 'H2'
                      ? 'pullThrough'
                      : role == 'N2'
                          ? 'longLoop'
                          : 'spliceOrTermination',
                  'partner': role == 'H2' ? 'p${3 - p}H2' : null,
                }
            ],
          }
      ],
      'settings': {
        'active': 1,
        'box': '5s Deep',
        'volumes': {...ConduitDB.boxVolumes, '5s Deep': 42.0},
        'wire': '12 AWG',
        'material': 'copper',
        'insulation': 'THHN',
        'mud': null,
        'extension': null,
        'extensionCount': 0,
        'devices': 1,
        'clamps': 1,
        'supports': 1,
        'terminals': 0,
        'ambient': null,
        'length': 625.0,
        'voltage': 277.0,
        'load': 75.0,
        'threePhase': true,
        'step': 'free',
        'setup': true,
        'neutralPrompt': true,
        'neutralCC': false
      },
      'connections': {
        'system': 'highVoltage',
        'showDevices': false,
        'deviceKinds': {'0': 'switchDevice'},
        'deviceLinks': [{'device': 0, 'wire': 'p1H1', 'pigtail': true}],
        'groundBar': true,
        'showInterior': true,
        'circuits': {
          for (var p = 1; p <= 2; p++) ...{
            'p${p}H1': [1],
            'p${p}H2': [3],
            'p${p}N1': [1, 3, 5]
          }
        },
        'panels': {for (var p = 1; p <= 2; p++) 'p${p}H1': 'Panel L2'},
        'colors': {'p1H1': 0xFF795548, 'p2H1': 0xFF795548},
        'splices': [
          ['p1H1', 'p2H1'],
          ['p1N1', 'p2N1']
        ]
      },
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
      'editable inventory validates IDs, partners and version before restoring',
      () async {
    SharedPreferences.setMockInitialValues({});
    final file = PipeFillFile.create(inventory());
    expect(PipeFillFile.decode(file.encode()).data, file.data);
    await PipeFillStore.save(file);
    expect((await PipeFillStore.load()).single.encode(), file.encode());
    for (final mutate in <void Function(Map)>[
      (m) => m['version'] = 99,
      (m) => m['kind'] = 'rack',
      (m) => m['payload']['pipes'][1]['wires'][1]['partner'] = 'missing',
      (m) => m['payload']['connections']['splices'][0].add('missing'),
      (m) => m['payload']['pipes'][1]['wires'][0]['id'] = 'p1H1',
    ]) {
      final copy = jsonDecode(file.encode()) as Map;
      mutate(copy);
      expect(
          () => PipeFillFile.decode(jsonEncode(copy)), throwsFormatException);
    }
    expect(() => PipeFillFile.decode('not a file'), throwsFormatException);
  });

  test('device file version preserves visibility and destinations and reads earlier files', () {
    final file = PipeFillFile.create(inventory());
    expect(jsonDecode(file.encode())['version'], 2);
    expect(PipeFillFile.decode(file.encode()).data['connections']['showDevices'], isFalse);
    for (final mutate in <void Function(Map)>[
      (m) => m['payload']['connections']['deviceLinks'][0]['device'] = 7,
      (m) => m['payload']['connections']['deviceLinks'][0]['wire'] = 'missing',
      (m) => m['payload']['connections']['deviceKinds']['0'] = 'unknown',
      (m) => m['payload']['connections']['deviceLinks'][0]['pigtail'] = false,
    ]) {
      final value = jsonDecode(file.encode()) as Map; mutate(value);
      expect(() => PipeFillFile.decode(jsonEncode(value)), throwsFormatException);
    }
    final old = jsonDecode(file.encode()) as Map;
    old['version'] = 1;
    for (final key in ['showDevices', 'deviceKinds', 'deviceLinks']) { old['payload']['connections'].remove(key); }
    final restored = PipeFillFile.decode(jsonEncode(old));
    expect(restored.data['connections']['showDevices'], isTrue);
    expect(restored.data['connections']['deviceLinks'], isEmpty);
    expect(restored.data['pipes'], file.data['pipes']);
  });

  for (final size in [const Size(360, 800), const Size(432, 960)]) {
    testWidgets('PW share, save and reopen retain working inventory at $size',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      String? shared;
      const channel = MethodChannel('pipe_and_wire/share');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
          (call) async {
        if (call.method == 'shareFile')
          shared = (call.arguments as Map)['text'];
        if (call.method == 'openFile') return shared;
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null));
      Future<void> tick() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }

      Future<void> menu(String label) async {
        await tester.tap(find.byKey(const ValueKey('pipe-fill-pw')));
        await tick();
        await tester.tap(find.text(label));
        await tick();
      }

      final original = PipeFillFile.create(inventory());
      await tester.pumpWidget(MaterialApp(
          theme: ThemeData.dark(),
          home: PipeAndBoxFill(initialFile: original)));
      await tick();
      await menu('Share editable file (.pw)');
      expect(shared, isNotNull);
      final exported = PipeFillFile.decode(shared!);
      expect(exported.data['pipes'], original.data['pipes']);
      expect(exported.data['connections'], original.data['connections']);
      expect(exported.data['settings'], original.data['settings']);
      expect(exported.data['results']['totalBoxVolume'], greaterThan(0));
      final text =
          pipeFillReportSections(exported).expand((s) => s.lines).join('\n');
      expect(text, contains('Panel L2'));
      expect(text, contains('C1/3/5'));
      expect(text, contains('Pass through: P1-H2 to P2-H2'));
      expect(text, contains('Splice: P1-H1 + P2-H1'));
      expect(text, contains('D1: Switch'));
      expect(text, contains('Pigtail from splice at P1-H1 to D1'));
      expect(text, contains('Device symbols hidden'));
      final bytes = await tester.runAsync(() =>
          buildPwReport('Pipe & Box Fill', pipeFillReportSections(exported)));
      expect(ascii.decode(bytes!.take(4).toList()), '%PDF');
      await tester
          .tap(find.byWidgetPredicate((w) => w is Hero && w.tag == 'box-hero'));
      await tick();
      expect(find.byKey(const ValueKey('box-design-pw')), findsOneWidget);
      expect(tester.getRect(find.byKey(const ValueKey('box-design-pw'))).right,
        lessThan(tester.getRect(find.text('Box Design')).left));
      final view = tester.widget<BoxInteriorView>(find.byType(BoxInteriorView));
      await tester.runAsync(() async {
        final diagram = await view.workspaceController!.capture!();
        expect(diagram, isNotNull);
        final pdf = await buildPwReport(
            'Pipe & Box Fill', pipeFillReportSections(exported),
            diagram: diagram);
        final output = File('build/pw_qa/pipe-box-fill.pdf');
        await output.parent.create(recursive: true);
        await output.writeAsBytes(pdf);
      });
      await tester.tap(find.byKey(const ValueKey('box-design-pw')));
      await tick();
      await tester.tap(find.text('Share editable file (.pw)'));
      await tick();
      expect(PipeFillFile.decode(shared!).data['connections'],
          original.data['connections']);
      await tester.pageBack();
      await tick();
      await menu('Save on this device');
      final saved = (await PipeFillStore.load()).single;
      await tester.pumpWidget(const SizedBox());
      await tick();
      await tester.pumpWidget(const MaterialApp(home: PipeAndBoxFill()));
      await tick();
      await menu('Open saved file');
      await tester.tap(find.textContaining(saved.label));
      await tick();
      await menu('Share editable file (.pw)');
      final reopened = PipeFillFile.decode(shared!);
      expect(reopened.data['pipes'], original.data['pipes']);
      expect(reopened.data['connections'], original.data['connections']);
      expect(reopened.data['results'], exported.data['results']);
      await menu('Open .pw file');
      await menu('Share editable file (.pw)');
      expect(PipeFillFile.decode(shared!).data['pipes'], original.data['pipes']);
      expect(PipeFillFile.decode(shared!).data['connections'], original.data['connections']);
      final hot = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_WireStepper' && (w as dynamic).label == 'H');
      for (var i=0; i<2; i++) {
        await tester.tap(find.descendant(of: hot, matching: find.byIcon(Icons.remove)));
        await tick();
      }
      await menu('Share editable file (.pw)');
      final reduced = PipeFillFile.decode(shared!).data;
      expect((reduced['connections']['panels'] as Map).containsKey('p2H1'), isFalse);
      expect((reduced['connections']['circuits'] as Map).containsKey('p2H2'), isFalse);
      expect(reduced['pipes'][0]['wires'][1]['partner'], isNull);
      expect(reduced['connections']['splices'], [['p1N1', 'p2N1']]);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tick();
    });
  }

  testWidgets('Details device type dropdown updates Box View and saved destinations', (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    Future<void> tick() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }
    final data = inventory();
    data['settings']['devices'] = 2;
    await tester.pumpWidget(MaterialApp(theme: ThemeData.dark(),
      home: PipeAndBoxFill(initialFile: PipeFillFile.create(data))));
    await tick();
    await tester.tap(find.byWidgetPredicate((w) => w is Hero && w.tag == 'box-hero'));
    await tick();
    await tester.tap(find.text('Details').first);
    await tick();
    final first = find.byKey(const ValueKey('box-details-device-0-switchDevice'));
    await tester.scrollUntilVisible(first, 220,
      scrollable: find.descendant(of: find.byKey(const PageStorageKey('box-details-scroll')),
        matching: find.byType(Scrollable)).first);
    await tester.tap(first);
    await tick();
    await tester.tap(find.text('Receptacle').last);
    await tick();
    await tester.tap(find.text('Box View').first);
    await tick();
    var plan = tester.widget<BoxInteriorView>(find.byType(BoxInteriorView)).connectionPlan!;
    expect(plan.deviceKinds[0], BoxDeviceKind.receptacle);
    expect(plan.deviceKinds[1], isNull);
    expect(plan.deviceLinks.single.wireId, 'p1H1');
    await tester.tap(find.text('Details').first);
    await tick();
    expect(find.byKey(const ValueKey('box-details-device-0-receptacle')), findsOneWidget);
    expect(find.byKey(const ValueKey('box-details-device-1-light')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('splice to pass-through updates visible fill before Done and supports undo cancel save', (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final data = inventory();
    data['connections']['deviceLinks'] = [];
    await tester.pumpWidget(MaterialApp(home: PipeAndBoxFill(
        initialFile: PipeFillFile.create(data))));
    Future<void> tick() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tick();
    }
    Finder key(String value) => find.byKey(ValueKey(value));
    BoxInteriorView view() => tester.widget<BoxInteriorView>(find.byType(BoxInteriorView));
    double volume() => double.parse(view().fillLabel.split(' / ').first);
    double percent() => double.parse(view().displayFillLabel!.split('%').first);
    await tick();
    await tap(find.byWidgetPredicate((w) => w is Hero && w.tag == 'box-hero'));
    final originalVolume = volume(), originalPercent = percent();
    Future<void> through() async {
      await tap(key('box-wire-end-p1H1'));
      await tap(key('box-wire-end-p2H1'));
      await tap(key('box-more-actions'));
      await tap(find.text('Pass through').last);
      await tap(key('box-connect-through'));
    }
    await through();
    expect(volume(), closeTo(originalVolume - 2.25, .001));
    expect(percent(), lessThan(originalPercent));
    // Inventory stays saved until Done; this is a live draft calculation.
    expect(view().pipes.first.wires.first.use.name, 'spliceOrTermination');
    await tap(key('box-undo'));
    expect(volume(), originalVolume);
    await tap(key('box-redo'));
    expect(volume(), closeTo(originalVolume - 2.25, .001));
    view().workspaceController!.cancel!();
    await tick();
    expect(volume(), originalVolume);
    await through();
    await tap(key('box-connections-done'));
    expect(volume(), closeTo(originalVolume - 2.25, .001));
    expect(view().pipes.first.wires.first.use.name, 'pullThrough');
    await tap(key('box-design-view-details'));
    await tap(key('box-design-view-box'));
    expect(volume(), closeTo(originalVolume - 2.25, .001));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tick();
  });

  testWidgets('Box View reset confirmation clears live connections and survives reopening', (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    Future<void> tick() async { await tester.pump(); await tester.pump(const Duration(milliseconds: 600)); }
    await tester.pumpWidget(MaterialApp(home: PipeAndBoxFill(initialFile: PipeFillFile.create(inventory()))));
    await tick();
    final box = find.byWidgetPredicate((w) => w is Hero && w.tag == 'box-hero');
    await tester.tap(box);
    await tick();
    final plan = tester.widget<BoxInteriorView>(find.byType(BoxInteriorView)).connectionPlan!;
    expect(plan.splices, isNotEmpty);
    await tester.tap(find.byKey(const ValueKey('box-view-reset')));
    await tick();
    await tester.tap(find.text('Reset').last);
    await tick();
    expect(plan.splices, isEmpty);
    expect(plan.circuits, isEmpty);
    expect(plan.colors, isEmpty);
    expect(plan.deviceLinks, isEmpty);
    expect(plan.undo, isEmpty);
    expect(plan.redo, isEmpty);
    await tester.pageBack();
    await tick();
    await tester.tap(box);
    await tick();
    final restored = tester.widget<BoxInteriorView>(find.byType(BoxInteriorView)).connectionPlan!;
    expect(restored.splices, isEmpty);
    expect(restored.workingDraft, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('device terminations, inside pigtails and outgoing switch legs keep the correct fill', (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    String? contents;
    const channel = MethodChannel('pipe_and_wire/share');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'shareFile') contents = (call.arguments as Map)['text'];
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    Future<void> tick() async { await tester.pump(); await tester.pump(const Duration(milliseconds: 600)); }
    for (final kind in ['direct', 'pigtail', 'switch']) {
      final data = inventory();
      final pipes = data['pipes'] as List;
      final roles = kind == 'direct' ? [['H1', 'N1'], <String>[]]
        : kind == 'pigtail' ? [['H1', 'N1'], ['H1']] : [['H1'], ['H1']];
      for (var p = 0; p < 2; p++) {
        pipes[p]['wires'] = [for (final role in roles[p])
          {...(pipes[p]['wires'] as List).cast<Map>().firstWhere((w) => w['id'] == 'p${p+1}$role'),
            'use': 'spliceOrTermination', 'partner': null}];
      }
      data['settings']['clamps'] = 0;
      data['settings']['supports'] = 0;
      data['connections']['splices'] = kind == 'pigtail' ? [['p1H1', 'p2H1']] : [];
      data['connections']['deviceKinds'] = {'0': kind == 'switch' ? 'switchDevice' : 'receptacle'};
      data['connections']['deviceLinks'] = [
        {'device': 0, 'wire': 'p1H1', 'pigtail': kind == 'pigtail'},
        {'device': 0, 'wire': kind == 'switch' ? 'p2H1' : 'p1N1', 'pigtail': false}];
      final ids = {for (final p in pipes) for (final w in p['wires']) w['id']};
      for (final field in ['circuits', 'panels', 'colors']) {
        (data['connections'][field] as Map).removeWhere((id, _) => !ids.contains(id));
      }
      await tester.pumpWidget(MaterialApp(home: PipeAndBoxFill(initialFile: PipeFillFile.create(data))));
      await tick();
      await tester.tap(find.byKey(const ValueKey('pipe-fill-pw')));
      await tick();
      await tester.tap(find.text('Share editable file (.pw)'));
      await tick();
      final file = PipeFillFile.decode(contents!);
      final results = file.data['results'];
      final expectedConductorVolume = kind == 'pigtail' ? 6.75 : 4.5;
      expect(results['conductorVolume'], expectedConductorVolume, reason: kind);
      expect(results['deviceVolume'], 4.5, reason: 'One ordinary #12 device yoke remains separate.');
      expect(results['totalBoxVolume'], expectedConductorVolume + 4.5, reason: kind);
      expect(file.data['connections']['deviceLinks'].length, 2);
      await tester.pumpWidget(const SizedBox());
      await tick();
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('swiping the main pipe switches the pipe edited by H/N/G', (tester) async {
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    String? contents;
    const channel = MethodChannel('pipe_and_wire/share');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'shareFile') contents = (call.arguments as Map)['text'];
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(MaterialApp(home: PipeAndBoxFill(initialFile: PipeFillFile.create(inventory()))));
    Future<void> tick() async { await tester.pump(); await tester.pump(const Duration(milliseconds: 600)); }
    await tick();
    final hot = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_WireStepper' && (w as dynamic).label == 'H');
    int count() => (tester.widget(hot) as dynamic).count as int;
    final pipe = find.byKey(const ValueKey('main-pipe-switch'));
    expect(count(), 2);
    await tester.drag(pipe, const Offset(0, 75)); await tick(); // Previous pipe.
    await tester.tap(find.descendant(of: hot, matching: find.byIcon(Icons.add))); await tick();
    expect(count(), 3);
    await tester.drag(pipe, const Offset(0, -75)); await tick(); // Next pipe.
    expect(count(), 2);
    await tester.tap(find.descendant(of: hot, matching: find.byIcon(Icons.remove))); await tick();
    expect(count(), 1);
    await tester.drag(pipe, const Offset(0, 75)); await tick();
    expect(count(), 3);
    await tester.drag(pipe, const Offset(0, 75)); await tick(); // Boundary: do not wrap.
    expect(count(), 3);
    expect(find.text('Pipe Dashboard'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('pipe-fill-pw'))); await tick();
    await tester.tap(find.text('Share editable file (.pw)')); await tick();
    final file = PipeFillFile.decode(contents!);
    expect(file.data['settings']['active'], 0);
    expect(file.data['pipes'][0]['wires'].length, 6);
    expect(file.data['pipes'][1]['wires'].length, 4);
    await tester.tap(pipe); await tick();
    expect(find.text('Pipe Dashboard'), findsOneWidget); // Tap still opens the detailed view.
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 12));
  });

  testWidgets('shared PW menu offers only actions supported by the tool',
      (tester) async {
    PwFileAction? selected;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            appBar: AppBar(actions: [
      PwFileButton(
          actions: const {PwFileAction.pdf, PwFileAction.share},
          onSelected: (a) => selected = a),
    ]))));
    await tester.tap(find.byType(PwFileButton));
    await tester.pumpAndSettle();
    expect(find.text('Open .pw file'), findsNothing);
    await tester.tap(find.text('Print / Share PDF'));
    await tester.pumpAndSettle();
    expect(selected, PwFileAction.pdf);
  });

  testWidgets('Rack PW fits a small phone app bar with larger text', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ChangeNotifierProvider(create: (_) => RackState(), child: MaterialApp(
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.3)), child: child!),
      home: const RackBuilderScreen())));
    await tester.pump(); await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const ValueKey('rack-pw')));
    await tester.pump(); await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Print / Share PDF'), findsOneWidget);
    expect(find.text('Share editable file (.pw)'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  test('shared PDF paginates a large inventory', () async {
    final bytes = await buildPwReport('Large inventory', [
      PwReportSection(
          'Conductors',
          List.generate(
              300, (i) => 'Conductor $i - 12 AWG THHN copper - Panel L2 - C1'))
    ]);
    final text = latin1.decode(bytes);
    expect(text, startsWith('%PDF'));
    expect(RegExp(r'/Type\s*/Page\b').allMatches(text).length, greaterThan(1));
  });

  test('large-wire report does not present estimated volume as a sizing check', () {
    final data = inventory();
    for (final p in data['pipes']) {
      for (final w in p['wires']) { w['size'] = '4 AWG'; }
    }
    final lines = pipeFillReportSections(PipeFillFile.create(data)).expand((s) => s.lines).join('\n');
    expect(lines, contains('Dimensional sizing applies'));
    expect(lines, isNot(contains('Box volume:')));
    expect(lines, contains('Entry wall: left'));
  });

  test('rack PDF uses the committed project material summary', () async {
    final rack = RackState()
      ..setPipeProgressionOffsets([0, 2], sizes: ['1', '1'])
      ..addStraightSegment(120, multiplier: 2);
    addTearDown(rack.dispose);
    final workspace = RackBranches(RackBranch(
        name: 'Main Rack',
        rack: rack,
        spacing: 2,
        centerToCenter: true,
        conduitType: 'EMT',
        benders: {},
        strutLength: 14));
    final sections = rackReportSections(workspace);
    expect(sections.first.lines.first,
        contains('${workspace.materials.sticks} stock sticks'));
    expect(sections.map((s) => s.title), contains('Main Rack'));
    final pdf = await buildPwReport('Rack Builder', sections);
    final output = File('build/pw_qa/rack.pdf');
    await output.parent.create(recursive: true);
    await output.writeAsBytes(pdf);
    expect(ascii.decode(pdf.take(4).toList()), '%PDF');
  });
}

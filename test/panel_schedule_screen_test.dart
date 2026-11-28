import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/panel_schedule_screen.dart';
import 'package:pipe_and_wire_clean/panel_schedule_math.dart';
import 'package:pipe_and_wire_clean/panel_circuit_editor.dart';
import 'package:pipe_and_wire_clean/dwelling_load_screen.dart';

const storage = 'dwelling_panel_schedule_v1';
void main() {
  testWidgets(
      'drag onto an occupied circuit and move its empty gap, then reopen',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(390, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    PanelSchedule? notified;
    Widget app() => MaterialApp(
            home: PanelScheduleScreen(
          sourceFingerprint: 'occupied-drop',
          seeds: [
            PanelCircuit(
                id: 'a',
                name: 'A',
                va: 1200,
                voltage: 120,
                slot: 1,
                locked: true),
            PanelCircuit(
                id: 'b',
                name: 'B',
                va: 600,
                voltage: 120,
                slot: 3,
                locked: true),
          ],
          onAllocationChanged: (panel) => notified = panel,
        ));
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    if (find.byTooltip('Hide tips').evaluate().isNotEmpty) {
      await t.tap(find.byTooltip('Hide tips'));
    }
    await t.pumpAndSettle();
    Future<void> drag(int from, int to) async {
      final source = find.byKey(ValueKey('panel-slot-$from'));
      await Scrollable.ensureVisible(t.element(source), alignment: .35);
      await t.pumpAndSettle();
      final destination = t.getCenter(find.byKey(ValueKey('panel-slot-$to')));
      final gesture = await t.startGesture(t.getCenter(source));
      await t.pump(const Duration(milliseconds: 600));
      await gesture.moveTo(destination);
      await t.pump(const Duration(milliseconds: 100));
      await gesture.up();
      await t.pumpAndSettle();
    }

    await drag(1, 3);
    expect(notified!.at(3)!.id, 'a');
    expect(notified!.at(1)!.id, 'b');
    expect(notified!.lineVa(2), 1200);
    await drag(2, 3);
    expect(notified!.at(3), isNull);
    expect(notified!.at(2)!.id, 'a');
    expect(notified!.lineVa(1), 1800);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    expect(notified!.at(3), isNull);
    expect(notified!.at(2)!.id, 'a');
    expect(t.takeException(), isNull);
  });
  testWidgets(
      'edge scrolling drops onto the space currently beneath the finger',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(390, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    PanelSchedule? notified;
    await t.pumpWidget(MaterialApp(
        home: PanelScheduleScreen(
            sourceFingerprint: 'edge',
            seeds: [
              PanelCircuit(
                  id: 'pair',
                  name: 'Range',
                  va: 12000,
                  voltage: 240,
                  slot: 2,
                  locked: true)
            ],
            onAllocationChanged: (panel) => notified = panel)));
    await t.pumpAndSettle();
    if (find.byTooltip('Hide tips').evaluate().isNotEmpty) {
      await t.tap(find.byTooltip('Hide tips'));
    }
    await t.pumpAndSettle();
    final from = find.byKey(const ValueKey('panel-slot-2'));
    await Scrollable.ensureVisible(t.element(from), alignment: .35);
    await t.pumpAndSettle();
    final scroll =
        t.state<ScrollableState>(find.byType(Scrollable).first).position;
    final before = scroll.pixels;
    final viewport = t.getRect(find.byType(SingleChildScrollView).first);
    final point = Offset(t.getCenter(from).dx, viewport.bottom - 16);
    final gesture = await t.startGesture(t.getCenter(from));
    await t.pump(const Duration(milliseconds: 600));
    await gesture.moveTo(point);
    await t.pump(const Duration(milliseconds: 500));
    expect(scroll.pixels, greaterThan(before));
    final hit = [
      for (var p = 1; p <= 40; p++)
        if (t.getRect(find.byKey(ValueKey('panel-slot-$p'))).contains(point)) p
    ].single;
    await gesture.up();
    await t.pumpAndSettle();
    expect(notified!.circuits.single.slot, hit);
    expect(notified!.at(hit + 2)!.id, 'pair');
    expect(t.takeException(), isNull);
  });
  testWidgets(
      'long press moves a two-pole pair from either half and saves the new spaces',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(390, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    PanelSchedule? notified;
    Widget app() => MaterialApp(
        home: PanelScheduleScreen(
            sourceFingerprint: 'drag',
            seeds: [
              PanelCircuit(
                  id: 'pair',
                  name: 'Range',
                  va: 12000,
                  voltage: 240,
                  slot: 2,
                  locked: true)
            ],
            onAllocationChanged: (panel) => notified = panel));
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    if (find.byTooltip('Hide tips').evaluate().isNotEmpty) {
      await t.tap(find.byTooltip('Hide tips'));
    }
    await t.pumpAndSettle();
    final from = find.byKey(const ValueKey('panel-slot-4'));
    final to = find.byKey(const ValueKey('panel-slot-6'));
    await Scrollable.ensureVisible(t.element(from), alignment: .35);
    await t.pumpAndSettle();
    final destination = t.getCenter(to);
    final gesture = await t.startGesture(t.getCenter(from));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('2-pole • both spaces move together'), findsOneWidget);
    await gesture.moveTo(destination);
    await t.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await t.pumpAndSettle();
    expect(notified!.circuits.single.slot, 4);
    expect(notified!.at(6)!.id, 'pair');
    expect(notified!.at(2), isNull);
    expect(find.text('2-POLE • 4 / 6'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    final saved = jsonDecode(prefs.getString(storage)!) as Map;
    expect(saved['circuits'][0]['slot'], 4);
    expect(saved['circuits'][0]['locked'], isTrue);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    expect(notified!.at(4)!.id, 'pair');
    expect(notified!.at(6)!.id, 'pair');
    expect(t.takeException(), isNull);
  });
  testWidgets(
      'two-pole spaces share an accent and either space edits the same circuit',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(
        home: PanelScheduleScreen(sourceFingerprint: 'paired', seeds: [
      PanelCircuit(
          id: 'cooking-0',
          name: 'Electric range',
          va: 12000,
          voltage: 240,
          slot: 2,
          locked: true),
    ])));
    await t.pumpAndSettle();
    expect(find.text('2-POLE • 2 / 4'), findsOneWidget);
    expect(find.text('LINKED • 2 / 4'), findsOneWidget);
    expect(find.byKey(const ValueKey('pair-bridge-cooking-0')), findsOneWidget);
    final upper =
        t.widget<Material>(find.byKey(const ValueKey('panel-slot-2')));
    final lower =
        t.widget<Material>(find.byKey(const ValueKey('panel-slot-4')));
    final empty =
        t.widget<Material>(find.byKey(const ValueKey('panel-slot-1')));
    expect(upper.color, lower.color);
    expect(upper.color, isNot(empty.color));
    await t.ensureVisible(find.byKey(const ValueKey('panel-slot-4')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('panel-slot-4')));
    await t.pumpAndSettle();
    expect(
        t
            .widget<PanelCircuitEditor>(find.byType(PanelCircuitEditor))
            .existing!
            .id,
        'cooking-0');
    expect(t.takeException(), isNull);
  });
  testWidgets(
      'saved imported panel refreshes automatically from new worksheet details',
      (t) async {
    final baseline = [
      PanelCircuit(id: 'fixed-0', name: 'Microwave', va: 1500, assumed: true)
    ];
    SharedPreferences.setMockInitialValues({
      storage: jsonEncode({
        'version': 1,
        'source': 'old',
        'spaces': 24,
        'sourceCircuits': baseline.map((c) => c.toJson()).toList(),
        'circuits': baseline.map((c) => c.toJson()).toList(),
      })
    });
    PanelSchedule? notified;
    await t.pumpWidget(MaterialApp(
        home: PanelScheduleScreen(
            seeds: [
          PanelCircuit(
              id: 'fixed-0',
              name: 'Microwave',
              va: 1500,
              voltage: 120,
              assumed: true)
        ],
            sourceFingerprint: 'current',
            onAllocationChanged: (panel) => notified = panel)));
    await t.pumpAndSettle();
    expect(notified!.pendingCount, 0);
    expect(find.text('OLDER SAVED PANEL'), findsNothing);
    final saved =
        jsonDecode((await SharedPreferences.getInstance()).getString(storage)!)
            as Map;
    expect(saved['source'], 'current');
    expect(saved['circuits'][0]['voltage'], 120);
    expect(saved['circuits'][0]['slot'], isNotNull);
    expect(t.takeException(), isNull);
  });
  testWidgets('partial saved panels do not show a final balance result',
      (t) async {
    final circuits = [
      PanelCircuit(id: 'known', name: 'Lighting', va: 1500, voltage: 120),
      PanelCircuit(id: 'missing', name: 'Older microwave', va: 1500),
    ];
    SharedPreferences.setMockInitialValues({
      storage: jsonEncode({
        'version': 1,
        'source': 'older',
        'sourceVa': 3000,
        'spaces': 24,
        'circuits': circuits.map((c) => c.toJson()).toList(),
      })
    });
    await t.pumpWidget(MaterialApp(
        home: PanelScheduleScreen(seeds: circuits, sourceFingerprint: 'new')));
    await t.pumpAndSettle();
    expect(find.text('LINE 1 • PARTIAL'), findsOneWidget);
    expect(find.text('LINE 2 • PARTIAL'), findsOneWidget);
    expect(find.text('LINE DIFFERENCE • CONNECTED SCENARIO'), findsNothing);
    expect(find.textContaining('OLDER SAVED PANEL'), findsOneWidget);
    expect(find.textContaining('Equipment voltage is missing'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  Future<void> tap(WidgetTester t, Finder target) async {
    await t.ensureVisible(target.first);
    await t.pumpAndSettle();
    await t.tap(target.first);
    await t.pumpAndSettle();
  }

  testWidgets(
      'example balances on a phone without overwriting the actual saved draft',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    if (Platform.environment['PW_PANEL_PREVIEW'] == '1') {
      await t.runAsync(() async {
        final font = await File('C:/Windows/Fonts/segoeui.ttf').readAsBytes();
        await (FontLoader('PanelPreview')
              ..addFont(Future.value(ByteData.sublistView(font))))
            .load();
        await (FontLoader('MaterialIcons')
              ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
            .load();
      });
    }
    await t.pumpWidget(MaterialApp(
        theme: ThemeData(
            brightness: Brightness.light,
            fontFamily: Platform.environment['PW_PANEL_PREVIEW'] == '1'
                ? 'PanelPreview'
                : null),
        home: RepaintBoundary(
            key: const ValueKey('panel-preview'),
            child: PanelScheduleScreen(sourceFingerprint: 'actual', seeds: [
              PanelCircuit(
                  id: 'actual', name: 'Actual load', va: 1800, voltage: 120)
            ]))));
    await t.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    final actual = prefs.getString(storage);
    await tap(t, find.text('Balancing example (optional)'));
    await tap(t, find.text('TRY BALANCING EXAMPLE'));
    expect(find.text('EXAMPLE • not your dwelling loads'), findsOneWidget);
    expect(find.text('40.00 A'), findsOneWidget);
    final scaffoldContext = t.element(find.byType(Scaffold));
    expect(Theme.of(scaffoldContext).brightness, Brightness.dark);
    expect(Theme.of(scaffoldContext).scaffoldBackgroundColor, Colors.black);
    await tap(t, find.text('AUTO-BALANCE'));
    expect(find.text('5.00 A'), findsOneWidget);
    expect(find.text('1 • L1'), findsOneWidget);
    expect(find.text('2 • L1'), findsOneWidget);
    expect(find.text('3 • L2'), findsOneWidget);
    expect(find.text('13 • L1'), findsNothing);
    expect(prefs.getString(storage), actual);
    if (Platform.environment['PW_PANEL_PREVIEW'] == '1') {
      if (find.byTooltip('Hide tips').evaluate().isNotEmpty) {
        await tap(t, find.byTooltip('Hide tips'));
      }
      ScaffoldMessenger.of(t.element(find.byType(PanelScheduleScreen)))
          .clearSnackBars();
      t
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await t.pumpAndSettle();
      final boundary = t.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('panel-preview')));
      Future<void> capture(String filename) async {
        await t.runAsync(() async {
          final picture = await boundary.toImage(pixelRatio: 2);
          final bytes =
              await picture.toByteData(format: ui.ImageByteFormat.png);
          await File('${Directory.systemTemp.path}/$filename')
              .writeAsBytes(bytes!.buffer.asUint8List());
          picture.dispose();
        });
      }

      await capture('pipe_wire_panel_preview.png');
      await Scrollable.ensureVisible(t.element(find.text('BREAKER POSITIONS')),
          alignment: 0);
      await t.pumpAndSettle();
      await capture('pipe_wire_panel_positions.png');
    }
    await tap(t, find.text('RETURN TO MY SCHEDULE'));
    expect(find.text('Actual load'), findsOneWidget);
    expect(find.text('EXAMPLE • not your dwelling loads'), findsNothing);
    expect(t.takeException(), isNull);
  });
  testWidgets(
      'dwelling Results opens the optional panel draft with connected load groups',
      (t) async {
    SharedPreferences.setMockInitialValues({
      'dwelling_general_2023_v1':
          '{"version":1,"area":"1500","small":"2","laundry":"1","practice":false}'
    });
    await t.pumpWidget(const MaterialApp(home: DwellingLoadScreen()));
    await t.pumpAndSettle();
    await tap(t, find.text('8. RESULTS'));
    await tap(t, find.text('START PANEL SCHEDULE'));
    expect(find.byType(PanelScheduleScreen), findsOneWidget);
    expect(find.text('General lighting / receptacles 1'), findsOneWidget);
    final raw = (await SharedPreferences.getInstance()).getString(storage)!;
    final saved = jsonDecode(raw) as Map;
    final entries = saved['circuits'] as List;
    expect(
        entries.length, 6); // 3 general circuits, 2 small appliance, 1 laundry
    expect(entries.first['va'], 1500); // no general-service demand factor
    expect(entries.every((e) => e['slot'] != null), isTrue);
    expect(t.takeException(), isNull);
  });
  testWidgets(
      'reviewing voltage, balancing and reopening preserve the actual draft',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    final seeds = [
      PanelCircuit(id: 'lighting', name: 'West lighting', va: 1200)
    ];
    Widget app() => MaterialApp(
        theme: ThemeData.dark(),
        home: PanelScheduleScreen(sourceFingerprint: 'one', seeds: seeds));
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    await tap(t, find.text('West lighting'));
    expect(find.byType(PanelCircuitEditor), findsOneWidget);
    expect(
        Theme.of(t.element(find.byType(Scaffold))).brightness, Brightness.dark);
    final voltage = t
        .widgetList<DropdownButtonFormField<int>>(
            find.byType(DropdownButtonFormField<int>))
        .firstWhere((w) => w.decoration.labelText == 'Circuit voltage / poles');
    voltage.onChanged!(120);
    await t.pumpAndSettle();
    final breaker = t
        .widgetList<DropdownButtonFormField<int>>(
            find.byType(DropdownButtonFormField<int>))
        .firstWhere((w) => w.decoration.labelText == 'Breaker rating (A)');
    breaker.onChanged!(20);
    await t.pumpAndSettle();
    await tap(t, find.text('SAVE CIRCUIT'));
    expect(find.text('AUTO-BALANCE'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    final saved = jsonDecode(prefs.getString(storage)!) as Map;
    final c = PanelCircuit.fromJson(
        Map<String, dynamic>.from((saved['circuits'] as List).single as Map));
    expect(c.voltage, 120);
    expect(c.breaker, 20);
    expect(c.slot, isNotNull);
    expect(c.watts, isNull);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    expect(find.text('West lighting'), findsOneWidget);
    expect(find.textContaining('1 assigned • 0 unassigned'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets(
      'switching to the example dismisses an undo from the actual draft',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(MaterialApp(
        home: PanelScheduleScreen(sourceFingerprint: 'actual', seeds: [
      PanelCircuit(
          id: 'actual', name: 'Actual circuit', va: 1200, voltage: 120, slot: 1)
    ])));
    await t.pumpAndSettle();
    await tap(t, find.text('Actual circuit'));
    await tap(t, find.text('REMOVE CIRCUIT'));
    expect(find.text('UNDO'), findsOneWidget);
    await tap(t, find.text('Balancing example (optional)'));
    await tap(t, find.text('TRY BALANCING EXAMPLE'));
    expect(find.text('UNDO'), findsNothing);
    await tap(t, find.text('RETURN TO MY SCHEDULE'));
    final saved =
        jsonDecode((await SharedPreferences.getInstance()).getString(storage)!)
            as Map;
    expect(saved['circuits'], isEmpty);
    expect(t.takeException(), isNull);
  });
  testWidgets(
      'corrupt saved schedule is preserved until an explicit new-draft action',
      (t) async {
    const bad = '{"version":99}';
    SharedPreferences.setMockInitialValues({storage: bad});
    await t.pumpWidget(const MaterialApp(
        home: PanelScheduleScreen(sourceFingerprint: 'new', seeds: [])));
    await t.pumpAndSettle();
    expect(find.textContaining('saved record was not changed'), findsWidgets);
    expect((await SharedPreferences.getInstance()).getString(storage), bad);
    expect(find.text('AUTO-BALANCE'), findsNothing);
    await tap(t, find.text('START NEW FROM CURRENT LOADS'));
    final saved =
        jsonDecode((await SharedPreferences.getInstance()).getString(storage)!)
            as Map;
    expect(saved['version'], 1);
    expect(saved['source'], 'new');
    expect(t.takeException(), isNull);
  });
}

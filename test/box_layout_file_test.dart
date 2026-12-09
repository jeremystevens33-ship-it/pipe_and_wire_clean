import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/box_layout_file.dart';
import 'package:pipe_and_wire_clean/box_layout_mode.dart';
import 'package:pipe_and_wire_clean/crew_packet.dart';
import 'package:pipe_and_wire_clean/pw_file_button.dart';

Map<String, dynamic> fixture() => {
      'pipes': ['1', '2'],
      'space': '1 1/2',
      'width': '24',
      'type': 0,
      'fitting': 0,
      'strutDepth': 1.625,
      'strutCount': 2,
      'depth': 12.0,
      'wall': 0.0,
      'active': 0,
      'view': {'showStruts': false, 'spacingCenters': true, 'reference': 1},
      'rows': [
        [
          1,
          ['1', '2'],
          '1 1/2',
          0,
          1.625,
          2,
          0.0,
          [4.25, 9.0],
          [1.625, .875],
          true,
          false,
          0.0,
          null
        ],
        [
          2,
          ['3/4', '1 1/4'],
          '2',
          1,
          .875,
          0,
          7.125,
          [4.25, 9.0],
          [],
          true,
          true,
          1.25,
          null
        ],
      ],
    };

void main() {
  test(
      'box file round trip retains editable geometry and separates crew packets',
      () {
    final packet = BoxLayoutFile.create(fixture());
    final read = BoxLayoutFile.decode(packet.encode());
    expect(read.layout, fixture());
    expect(read.id, packet.id);
    expect(read.created, packet.created);
    expect(() => CrewPacket.decode(packet.encode()), throwsFormatException);
    final crew = CrewPacket(
        kind: 'report', sender: 'Test', job: 'Job', payload: {'message': 'Hi'});
    expect(() => BoxLayoutFile.decode(crew.encode()), throwsFormatException);
    expect(CrewPacket.decode(crew.encode()).payload['message'], 'Hi');
  });
  test('rejects damaged, unsupported, oversized and inconsistent files', () {
    final encoded = BoxLayoutFile.create(fixture()).encode();
    void reject(void Function(Map<String, dynamic>) change) {
      final value = jsonDecode(encoded) as Map<String, dynamic>;
      change(value);
      expect(
          () => BoxLayoutFile.decode(jsonEncode(value)), throwsFormatException);
    }

    reject((v) => v['version'] = 2);
    reject((v) => v['payload']['layoutVersion'] = 2);
    reject((v) => v['payload']['layout']['rows'][0][7] = [4]);
    reject((v) => v['payload']['layout']['rows'][1][0] = 1);
    reject((v) => v['payload']['layout']['rows'][0][1][0] = '--');
    reject((v) => v['payload']['layout']['width'] = '1/0');
    reject((v) => v['payload']['layout']['active'] = 9);
    reject((v) => v['payload']['layout']['rows'][0][3] = 99);
    reject((v) => v['payload']['layout']['rows'][0][8] = [-1]);
    reject((v) => v['payload']['layout']['pipes'] = ['4']);
    expect(() => BoxLayoutFile.decode('not json'), throwsFormatException);
    expect(() => BoxLayoutFile.decode(' ' * (BoxLayoutFile.maxBytes + 1)),
        throwsFormatException);
  });
  test('untrusted view state cannot inject invalid editor values', () {
    final data = fixture();
    data['view'] = {
      'showStruts': false,
      'reference': 100,
      'workScale': 'bad',
      'pipe': -9
    };
    expect(BoxLayoutFile.create(data).layout['view'], {'showStruts': false});
  });

  testWidgets(
      'file preview cancels safely, imports to MR, and shares an editable copy',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.binding.setSurfaceSize(const Size(430, 900));
    addTearDown(() => t.binding.setSurfaceSize(null));
    var contents = BoxLayoutFile.create(fixture()).encode();
    var cancelPicker = false;
    Map<dynamic, dynamic>? shared;
    final fullscreenModes = <bool>[];
    const channel = MethodChannel('pipe_and_wire/share');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'openFile') return cancelPicker ? null : contents;
      if (call.method == 'shareFile') shared = call.arguments as Map;
      return null;
    });
    messenger.setMockMethodCallHandler(
        const MethodChannel('pipe_and_wire/box_view'), (call) async {
      if (call.method == 'fullscreen')
        fullscreenModes.add(call.arguments as bool);
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      messenger.setMockMethodCallHandler(
          const MethodChannel('pipe_and_wire/box_view'), null);
    });
    await t.pumpWidget(MaterialApp(
        theme: ThemeData.dark(), home: const BoxLayoutModeScreen()));
    await t.pump();
    Future<void> tap(String key) async {
      if (key == 'box-open-layout-file') {
        t
            .widget<PwFileButton>(find.byKey(const ValueKey('box-layout-pw')))
            .onSelected(PwFileAction.open);
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
        return;
      }
      final control = find.byKey(ValueKey(key));
      await t.ensureVisible(control);
      await t.pump();
      await t.tap(control);
      await t.pump(const Duration(milliseconds: 400));
    }

    cancelPicker = true;
    await tap('box-open-layout-file');
    expect(find.text('Open shared box layout?'), findsNothing);
    expect(
        (await SharedPreferences.getInstance())
            .getString('box_layout_memory_v1'),
        isNull);
    cancelPicker = false;
    await tap('box-open-layout-file');
    expect(find.text('Open shared box layout?'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pump(const Duration(milliseconds: 400));
    expect(
        (await SharedPreferences.getInstance())
            .getString('box_layout_memory_v1'),
        isNull);
    await tap('box-open-layout-file');
    await tap('box-file-import-confirm');
    await t.pump(const Duration(milliseconds: 400));
    final memory = jsonDecode((await SharedPreferences.getInstance())
        .getString('box_layout_memory_v1')!);
    expect(memory['layouts'][0]['rows'], fixture()['rows']);
    final memoryBeforeCancel = (await SharedPreferences.getInstance())
        .getString('box_layout_memory_v1');
    cancelPicker = true;
    await tap('box-open-layout-file');
    expect(find.text('Open shared box layout?'), findsNothing);
    expect(
        (await SharedPreferences.getInstance())
            .getString('box_layout_memory_v1'),
        memoryBeforeCancel);
    cancelPicker = false;
    expect(find.byKey(const ValueKey('box-open-layout-file')), findsNothing);
    fullscreenModes.clear();
    t
        .widget<PwFileButton>(find.byKey(const ValueKey('box-layout-pw')))
        .onSelected(PwFileAction.share);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(shared!['filename'], 'box-layout.pw');
    expect(BoxLayoutFile.decode(shared!['text'] as String).layout['rows'],
        fixture()['rows']);
    expect(fullscreenModes, [false],
        reason: 'Normal PW sharing must not enable immersive mode');
    final menu = t.widget<PwFileButton>(find.byKey(const ValueKey('box-layout-pw')));
    menu.onSelected(PwFileAction.save);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect((await BoxLayoutStore.load()).single.layout['rows'], fixture()['rows']);
    menu.onSelected(PwFileAction.recall);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.textContaining('Box Layout ·'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('box-file-import-confirm')), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pump(const Duration(milliseconds: 400));
    await tap('box-expand-layout');
    fullscreenModes.clear();
    await tap('box-expanded-print');
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('Share editable file (.pw)'));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    expect(shared, isNotNull);
    expect(shared!['filename'], 'box-layout.pw');
    expect(fullscreenModes, [false, true],
        reason: 'Expanded sharing should restore its immersive view');
    final exported = BoxLayoutFile.decode(shared!['text'] as String);
    expect(exported.layout['rows'], fixture()['rows']);
    expect(exported.layout['view']['showStruts'], false);
    await tap('box-expanded-close');
    await t.pump(const Duration(milliseconds: 400));
    // Import another layout: the first one remains available as the older MR entry.
    await t.ensureVisible(find.text('START NEW BOX'));
    await t.tap(find.text('START NEW BOX'));
    await t.pump(const Duration(milliseconds: 400));
    contents = BoxLayoutFile.create({...fixture(), 'width': '30'}).encode();
    await tap('box-open-layout-file');
    await tap('box-file-import-confirm');
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Open shared box layout?'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('box_layout_memory_v1')!;
    final history = jsonDecode(saved)['layouts'] as List;
    expect(history[0]['width'], '30');
    expect(history.any((v) => v['width'] == '24'), true);
    contents = 'damaged';
    await t.ensureVisible(find.text('START NEW BOX'));
    await t.tap(find.text('START NEW BOX'));
    await t.pump(const Duration(milliseconds: 400));
    await tap('box-open-layout-file');
    expect(find.text('Box Layout file'), findsOneWidget);
    expect(prefs.getString('box_layout_memory_v1'), saved);
    await t.tap(find.text('OK'));
    await t.pump(const Duration(milliseconds: 400));
    expect(t.takeException(), isNull);
    // Cancelling the native picker returns without opening a preview or changing MR.
    messenger.setMockMethodCallHandler(channel, (call) async => null);
    await tap('box-open-layout-file');
    expect(find.text('Open shared box layout?'), findsNothing);
    expect(prefs.getString('box_layout_memory_v1'), saved);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pipe_and_wire_clean/rack_builder_11.dart';
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'package:pipe_and_wire_clean/rack_branches.dart';
import 'package:pipe_and_wire_clean/rack_project_file.dart';
import 'package:pipe_and_wire_clean/keypad_6.dart';
import 'package:pipe_and_wire_clean/pw_file_button.dart';

void main() {
  testWidgets(
      'Save remembers name; Share skips naming and exports current rack',
      (t) async {
    SharedPreferences.setMockInitialValues({'job_board_tips_hidden_v1': true});
    t.view.physicalSize = const Size(430, 932);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final calls = <MethodCall>[];
    const channel = MethodChannel('pipe_and_wire/share');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    final rack = RackState()
      ..setPipeProgressionOffsets([0], sizes: ['1"'])
      ..addStraightSegment(120);
    addTearDown(rack.dispose);
    await t.pumpWidget(MaterialApp(
        home: ChangeNotifierProvider.value(
            value: rack,
            child: RackBuilderScreen(
                branch: RackBranch(
                    name: 'Main Rack',
                    rack: rack,
                    spacing: 2,
                    centerToCenter: true,
                    conduitType: 'EMT',
                    benders: {},
                    strutLength: 12)))));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    final menu = t.widget<PwFileButton>(find.byKey(const ValueKey('rack-pw')));
    menu.onSelected(PwFileAction.save);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Name this rack'), findsOneWidget);
    final keys = t.widget<AlphaInputKeypad>(find.byType(AlphaInputKeypad));
    for (final key in ['R', 'A', 'C', 'K', 'SPACE', '1', '✔']) {
      keys.onTap(key);
    }
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect((await RackProjectStore.load()).single.name, 'RACK 1');
    rack.addStraightSegment(24);
    t
        .widget<PwFileButton>(find.byKey(const ValueKey('rack-pw')))
        .onSelected(PwFileAction.open);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(calls.where((c) => c.method == 'openFile'), hasLength(1));
    expect(rack.runSequence, hasLength(2));
    expect(find.text('Open shared rack?'), findsNothing);
    t
        .widget<PwFileButton>(find.byKey(const ValueKey('rack-pw')))
        .onSelected(PwFileAction.share);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Name this rack'), findsNothing);
    final shared =
        calls.singleWhere((c) => c.method == 'shareFile').arguments as Map;
    expect(shared['filename'], 'rack-1.pw');
    final exported = RackProjectFile.decode(shared['text'] as String);
    expect(exported.name, 'RACK 1');
    final restored = exported.restore();
    expect(restored.branches.single.rack.runSequence.length, 2);
    for (final branch in restored.branches) {
      branch.rack.dispose();
    }
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}

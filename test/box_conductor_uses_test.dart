import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_conductor_uses.dart';

void main() {
  BoxConductorEntry entry(String id, String pipe, {double volume = 2.25,
    String size = '12', BoxConductorUse use = BoxConductorUse.spliceOrTermination,
    String? partner}) => BoxConductorEntry(id: id, pipeId: pipe, label: 'Pipe $pipe · H · #$size',
      matchKey: size, volume: volume, use: use, partnerId: partner);

  test('each splice end uses its own size; unbroken wire once, long loop twice', () {
    expect(boxConductorVolume([entry('a', '1'), entry('b', '2', volume: 2.5, size: '10')]), 4.75);
    expect(boxConductorVolume([entry('a', '1', use: BoxConductorUse.pullThrough)]), 2.25);
    expect(boxConductorVolume([entry('a', '1', use: BoxConductorUse.longLoop)]), 4.5);
    for (final use in [BoxConductorUse.pullThrough, BoxConductorUse.longLoop]) {
      expect(boxConductorVolume([entry('a', '1', use: use, partner: 'b'),
        entry('b', '2', use: use, partner: 'a')]), use == BoxConductorUse.longLoop ? 4.5 : 2.25);
    }
  });

  test('stale, mismatched or splice links cannot discard conductor fill', () {
    expect(boxConductorVolume([entry('a', '1', use: BoxConductorUse.pullThrough, partner: 'gone')]), 2.25);
    expect(boxConductorVolume([entry('a', '1', partner: 'b'), entry('b', '2', partner: 'a')]), 4.5);
    expect(boxConductorVolume([entry('a', '1', use: BoxConductorUse.pullThrough, partner: 'b'),
      entry('b', '2', size: '10', volume: 2.5, use: BoxConductorUse.pullThrough, partner: 'a')]), 4.75);
  });

  testWidgets('compact conductor editor saves reciprocal pairs and Cancel discards a draft', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final entries = [entry('a', '1'), entry('b', '2')];
    Map<String, BoxConductorChoice>? result;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) => Scaffold(
      body: TextButton(onPressed: () async {
        result = await showDialog<Map<String, BoxConductorChoice>>(context: context,
          builder: (_) => BoxConductorUsesDialog(entries: entries));
      }, child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final use = find.byKey(const ValueKey('box-conductor-use-a'));
    await tester.scrollUntilVisible(use, 120, scrollable: find.byType(Scrollable).first);
    await tester.tap(use);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unbroken pull-through · 1').last);
    await tester.pumpAndSettle();
    final partner = find.byKey(const ValueKey('box-conductor-partner-a'));
    await tester.scrollUntilVisible(partner, 80, scrollable: find.byType(Scrollable).first);
    await tester.tap(partner);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pipe 2 · H · #12').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('box-conductor-uses-save')));
    await tester.pumpAndSettle();
    expect(result!['a']!.partnerId, 'b');
    expect(result!['b']!.partnerId, 'a');
    expect(result!['b']!.use, BoxConductorUse.pullThrough);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(entries.first.use, BoxConductorUse.spliceOrTermination);
    expect(tester.takeException(), isNull);
  });
}

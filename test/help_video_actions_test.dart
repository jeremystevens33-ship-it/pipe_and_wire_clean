import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/help_video_actions.dart';

void main() {
  testWidgets(
      'screen help opens channel fallback and OK dismisses independently',
      (t) async {
    final launched = <Map<dynamic, dynamic>>[];
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      if (call.method == 'launch') {
        launched.add(Map<dynamic, dynamic>.from(call.arguments as Map));
        return launched.length == 2;
      }
      return false;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (c) => TextButton(
                    onPressed: () => showDialog<void>(
                        context: c,
                        builder: (dialog) => AlertDialog(
                                title: const Text('Kick 90'),
                                actions: [
                                  HelpVideoActions(
                                      screen: 'Kick 90',
                                      onClose: () => Navigator.pop(dialog))
                                ])),
                    child: const Text('Help'))))));
    await t.tap(find.text('Help'));
    await t.pumpAndSettle();
    expect(t.getCenter(find.text('YouTube')).dx,
        lessThan(t.getCenter(find.text('OK')).dx));
    await t.tap(find.text('YouTube'));
    await t.pumpAndSettle();
    expect(launched.length, 2);
    expect(
        launched.every((a) => a['url'] == pipeAndWireYouTubeChannel), isTrue);
    expect(find.byType(AlertDialog), findsOneWidget);
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });
}

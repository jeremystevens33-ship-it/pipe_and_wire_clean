import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/help_video_actions.dart';

void main() {
  testWidgets('help without a published video has only a close action', (t) async {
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
    expect(find.text('YouTube'), findsNothing);
    expect(find.byIcon(Icons.play_circle_fill), findsNothing);
    expect(find.text('Walkthrough coming soon'), findsNothing);
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });
}

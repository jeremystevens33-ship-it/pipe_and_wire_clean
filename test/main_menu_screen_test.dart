import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/main_menu_screen.dart';

void main() {
  testWidgets('Opening a main menu section closes the last and shows its tools',
      (tester) async {
    tester.view.physicalSize = const Size(390, 680);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Serve local font bytes for Orbitron so the menu needs no network in tests.
    final messenger = tester.binding.defaultBinaryMessenger;
    const codec = StandardMessageCodec();
    const weights = ['Bold', 'ExtraBold', 'Black'];
    messenger.setMockMessageHandler('flutter/assets', (message) async {
      final key = const StringCodec().decodeMessage(message);
      if (key == 'AssetManifest.bin') {
        final bytes = await messenger.delegate.send('flutter/assets', message);
        final assets = Map<Object?, Object?>.of(codec.decodeMessage(bytes) as Map);
        for (final weight in weights) {
          final asset = 'Orbitron-$weight.ttf';
          assets[asset] = [{'asset': asset}];
        }
        return codec.encodeMessage(assets);
      }
      if (key != null && key.startsWith('Orbitron-')) {
        return messenger.delegate.send('flutter/assets',
            const StringCodec().encodeMessage('fonts/MaterialIcons-Regular.otf'));
      }
      return messenger.delegate.send('flutter/assets', message);
    });
    addTearDown(() => messenger.setMockMessageHandler('flutter/assets', null));

    await tester.pumpWidget(const MaterialApp(home: MainMenuScreen()));
    Future<void> open(String title) async {
      await tester.ensureVisible(find.text(title));
      await tester.tap(find.text(title));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));
    }

    void expectVisible(String label) {
      final viewport = tester.getRect(find.byType(SingleChildScrollView));
      final item = tester.getRect(find.text(label));
      expect(item.top, greaterThanOrEqualTo(viewport.top));
      expect(item.bottom, lessThanOrEqualTo(viewport.bottom));
    }

    await open('Calculators');
    expectVisible('Triangle + Shrink');
    await open('Tools & Reference');
    expect(find.text('Triangle + Shrink'), findsNothing);
    expectVisible('Tools & Reference');
    expectVisible('Power Hub Solver');
    await open('Tools & Reference');
    expect(find.text('Power Hub Solver'), findsNothing);
  });
}

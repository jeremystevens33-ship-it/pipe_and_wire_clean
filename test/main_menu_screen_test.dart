import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/main_menu_screen.dart';
import 'package:pipe_and_wire_clean/power_equations_solver.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final size in [
    const Size(390, 680),
    const Size(390, 844),
    const Size(430, 932)
  ]) {
    testWidgets('Menu sections, logo and Home return at $size', (tester) async {
      SharedPreferences.setMockInitialValues(
          {'job_board_tips_hidden_v1': true});
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Serve local font bytes for Orbitron so the menu needs no network in tests.
      final messenger = tester.binding.defaultBinaryMessenger;
      final fontBytes = await tester.runAsync(() async => ByteData.sublistView(
          await File('C:/Windows/Fonts/segoeui.ttf').readAsBytes()));
      const codec = StandardMessageCodec();
      const weights = ['Bold', 'ExtraBold', 'Black'];
      messenger.setMockMessageHandler('flutter/assets', (message) async {
        final key = const StringCodec().decodeMessage(message);
        if (key == 'AssetManifest.bin') {
          final bytes =
              await messenger.delegate.send('flutter/assets', message);
          final assets =
              Map<Object?, Object?>.of(codec.decodeMessage(bytes) as Map);
          for (final weight in weights) {
            final asset = 'Orbitron-$weight.ttf';
            assets[asset] = [
              {'asset': asset}
            ];
          }
          return codec.encodeMessage(assets);
        }
        if (key != null && key.startsWith('Orbitron-')) {
          return fontBytes;
        }
        return messenger.delegate.send('flutter/assets', message);
      });
      addTearDown(
          () => messenger.setMockMessageHandler('flutter/assets', null));

      await tester.pumpWidget(RepaintBoundary(
          key: const ValueKey('menu-capture'),
          child: MaterialApp(
              home: Builder(
                  builder: (context) => Scaffold(
                      body: TextButton(
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const MainMenuScreen())),
                          child: const Text('Opening screen')))))));
      await tester.tap(find.text('Opening screen'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.runAsync(() async {
        // Let asset decoding finish before taking the preview.
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pump();
      void expectLogoClear() {
        final panel =
            tester.getRect(find.byKey(const ValueKey('main-menu-panel')));
        final logo = tester.getRect(find.byType(ClipRect).last);
        expect(logo.height, greaterThan(0));
        expect(logo.top, greaterThanOrEqualTo(panel.bottom + 15));
        expect(logo.bottom, lessThan(tester.view.physicalSize.height));
      }

      expectLogoClear();
      const linksChannel = MethodChannel('plugins.flutter.io/url_launcher');
      final launched = <Map<dynamic, dynamic>>[];
      messenger.setMockMethodCallHandler(linksChannel, (call) async {
        if (call.method == 'launch') {
          launched.add(Map<dynamic, dynamic>.from(call.arguments as Map));
          return launched.length.isEven; // First mode rejected; fallback works.
        }
        return false;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(linksChannel, null));
      for (final entry in [
        ('YOUTUBE', 'https://www.youtube.com/@pipeandwire'),
        ('WEB', 'https://pipeandwireapp.com'),
      ]) {
        await tester.tap(find.text(entry.$1));
        await tester.pump();
        expect(launched.length, entry.$1 == 'YOUTUBE' ? 2 : 4);
        expect(launched.last['url'], entry.$2);
        expect(launched[launched.length - 2]['useSafariVC'], isFalse);
        expect(launched.last['useSafariVC'], isTrue);
      }
      await tester.runAsync(() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('menu-capture')));
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory('build/menu_fit_qa').createSync(recursive: true);
        File('build/menu_fit_qa/menu_${size.height.toInt()}.png')
            .writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
      Future<void> open(String title) async {
        await tester.ensureVisible(find.text(title));
        await tester.tap(find.text(title));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 260));
        await tester.pump(const Duration(milliseconds: 300));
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
      expectLogoClear();
      expect(find.text('Triangle + Shrink'), findsNothing);
      expectVisible('Tools & Reference');
      await tester.ensureVisible(find.text('Power Hub Solver'));
      await tester.pump(const Duration(milliseconds: 300));
      expectVisible('Power Hub Solver');
      final menuButton = tester.widget<InkWell>(find
          .ancestor(
              of: find.text('Power Hub Solver'), matching: find.byType(InkWell))
          .first);
      expect(menuButton.splashFactory, NoSplash.splashFactory);
      await tester.tap(find.text('Power Hub Solver'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(PowerEquationsSolver), findsOneWidget);
      await tester.tap(find.byIcon(Icons.home));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(MainMenuScreen), findsOneWidget);
      expect(find.text('Power Hub Solver'), findsNothing);
      expectLogoClear();
      expect(find.text('Opening screen'), findsNothing);
      expect(Navigator.of(tester.element(find.byType(MainMenuScreen))).canPop(),
          isFalse);
      await open('Tools & Reference');
      await open('Tools & Reference');
      expect(find.text('Power Hub Solver'), findsNothing);
    });
  }
}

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
  for (final profile in [
    (const Size(390, 680), 1.0),
    (const Size(390, 844), 1.0),
    (const Size(430, 932), 1.0),
    (const Size(360, 800), 1.0),
    (const Size(320, 568), 1.3),
    (const Size(844, 390), 1.0),
  ]) {
    final size = profile.$1;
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
      await (FontLoader('MenuPreview')..addFont(Future.value(fontBytes!)))
          .load();
      const codec = StandardMessageCodec();
      final policyBytes = await tester.runAsync(() async => ByteData.sublistView(
          await File('website/site/privacy.txt').readAsBytes()));
      const weights = ['Bold', 'ExtraBold', 'Black'];
      messenger.setMockMessageHandler('flutter/assets', (message) async {
        final key = const StringCodec().decodeMessage(message);
        if (key == 'website/site/privacy.txt') return policyBytes;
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
              theme: ThemeData(
                  fontFamily: 'MenuPreview',
                  platform: size.width == 390
                      ? TargetPlatform.iOS
                      : TargetPlatform.android),
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(profile.$2)),
                  child: child!),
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
      Future<void> capture(String name) async {
        await tester.runAsync(() async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('menu-capture')));
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          Directory('build/menu_fit_qa').createSync(recursive: true);
          File('build/menu_fit_qa/${name}_${size.height.toInt()}.png')
              .writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      void expectLogoClear() {
        final panel =
            tester.getRect(find.byKey(const ValueKey('main-menu-panel')));
        final logo =
            tester.getRect(find.byKey(const ValueKey('main-menu-logo-frame')));
        expect(logo.height, greaterThan(0));
        expect(logo.top, greaterThanOrEqualTo(panel.bottom + 7));
        expect(logo.bottom,
            lessThanOrEqualTo(tester.view.physicalSize.height - 34 - 8 + .01));
        expect(logo.left, greaterThanOrEqualTo(8));
        expect(logo.right, lessThanOrEqualTo(size.width - 8));
      }

      expectLogoClear();
      final initialLogo =
          tester.getRect(find.byKey(const ValueKey('main-menu-logo-frame')));
      if (size.height >= 680)
        expect(initialLogo.width, greaterThan(size.width * .60));
      expect(find.text('YOUTUBE'), findsNothing);
      expect(find.text('WEB'), findsNothing);
      expect(find.text('UPLOAD'), findsNothing);
      if (size.height >= 800 && size.width < size.height) {
        final viewport = tester.getRect(find.byType(SingleChildScrollView));
        final code = tester.getRect(find.ancestor(
            of: find.text('Code'), matching: find.byType(ListTile)));
        expect(viewport.bottom - code.bottom, closeTo(13.2, .1),
            reason: 'Closed border should hug the final heading');
      }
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
      await tester.tap(find.byKey(const ValueKey('main-menu-links')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(Dialog), findsOneWidget);
      await capture('links');
      await tester.tap(find.byTooltip('Close links'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(Dialog), findsNothing);
      expect(launched, isEmpty);
      for (final entry in [
        ('YouTube', 'https://www.youtube.com/@pipeandwire'),
        ('Website', 'https://pipeandwireapp.com'),
      ]) {
        await tester.tap(find.byKey(const ValueKey('main-menu-links')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text(entry.$1));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(launched.length, entry.$1 == 'YouTube' ? 2 : 4);
        expect(launched.last['url'], entry.$2);
        expect(launched[launched.length - 2]['useSafariVC'], isFalse);
        expect(launched.last['useSafariVC'], isTrue);
      }
      await tester.tap(find.byKey(const ValueKey('main-menu-links')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Upload'), findsNothing);
      final policy = find.text('Privacy Policy');
      rootBundle.evict('website/site/privacy.txt');
      await tester.ensureVisible(policy);
      await tester.pump();
      await tester.tap(policy);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Pipe & Wire Privacy Policy'), findsOneWidget);
      expect(find.text('Voice entry'), findsOneWidget);
      await tester.ensureVisible(find.text('Privacy questions'));
      await tester.pump();
      expect(find.text('Privacy questions').hitTestable(), findsOneWidget);
      expect(launched, hasLength(4));
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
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
        expect(item.top, greaterThanOrEqualTo(viewport.top - .01));
        expect(item.bottom, lessThanOrEqualTo(viewport.bottom + .01));
      }

      await open('Calculators');
      expectLogoClear();
      final expandedLogo =
          tester.getRect(find.byKey(const ValueKey('main-menu-logo-frame')));
      expect(expandedLogo.width, closeTo(initialLogo.width, .25));
      expect(expandedLogo.height, closeTo(initialLogo.height, .25));
      expect(expandedLogo.top, closeTo(initialLogo.top, .25));
      if (size.height < 800 || size.width > size.height) {
        await tester.ensureVisible(find.text('Triangle + Shrink'));
      }
      expectVisible('Triangle + Shrink');
      if (size.height >= 800 && size.width < size.height) {
        final section = tester.getRect(find.ancestor(
            of: find.text('Calculators'),
            matching: find.byType(ExpansionTile)));
        final viewport = tester.getRect(find.byType(SingleChildScrollView));
        expect(section.top, greaterThanOrEqualTo(viewport.top - .01));
        expect(section.bottom, lessThanOrEqualTo(viewport.bottom + .01));
        expect(section.top - viewport.top, closeTo(13.2, .1));
        expect(viewport.bottom - section.bottom, closeTo(13.2, .1));
        expectVisible('Radius / Arc Finder');
        final cards = [
          'Triangle + Shrink',
          'Box Layout',
          'Feet - Inch - Fraction',
          'Pipe + Box Fill / Derate + V Drop',
          'Load Calculator',
          'Radius / Arc Finder',
        ];
        for (final title in cards) {
          expectVisible(title);
          final button = find
              .ancestor(of: find.text(title), matching: find.byType(InkWell))
              .first;
          expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
        }
        final label = tester.widget<Text>(find.text(cards[3]));
        expect(label.maxLines, 1);
        await capture('calculators');
      }
      await open('Pipe');
      if (size.height >= 800 && size.width < size.height) {
        expectVisible('Kick 90');
        expectVisible('Rack Builder');
        final section = tester.getRect(find.ancestor(
            of: find.text('Pipe'), matching: find.byType(ExpansionTile)));
        final viewport = tester.getRect(find.byType(SingleChildScrollView));
        expect(section.top, greaterThanOrEqualTo(viewport.top - .01));
        expect(section.bottom, lessThanOrEqualTo(viewport.bottom + .01));
        expect(section.top - viewport.top, closeTo(13.2, .1));
        expect(viewport.bottom - section.bottom, closeTo(13.2, .1));
      }
      await open('Tools & Reference');
      expect(tester.getRect(find.byKey(const ValueKey('main-menu-logo-frame'))),
          expandedLogo);
      expectLogoClear();
      expect(find.text('Triangle + Shrink'), findsNothing);
      expectVisible('Tools & Reference');
      if (size.height >= 800 && size.width < size.height) {
        expectVisible('Calculators');
        expectVisible('Job Board');
        final viewport = tester.getRect(find.byType(SingleChildScrollView));
        final topCard = tester.getRect(find.ancestor(
            of: find.text('Calculators'),
            matching: find.byType(ExpansionTile)));
        final bottomCard = tester.getRect(find.ancestor(
            of: find.text('Job Board'), matching: find.byType(ListTile)));
        expect(topCard.top - viewport.top, closeTo(13.2, .1));
        expect(viewport.bottom - bottomCard.bottom, closeTo(13.2, .1));
        await capture('tools');
      }
      await tester.ensureVisible(find.text('Power Hub Solver'));
      await tester.pump(const Duration(milliseconds: 300));
      expectVisible('Power Hub Solver');
      final menuButton = tester.widget<InkWell>(find
          .ancestor(
              of: find.text('Power Hub Solver'), matching: find.byType(InkWell))
          .first);
      expect(menuButton.splashFactory, NoSplash.splashFactory);
      // Destination layout has separate fit coverage; these profiles exercise
      // the menu and link popup, including landscape and enlarged text.
      if (size.width < 375 || size.width > size.height) return;
      final toolsController = tester
          .widget<ExpansionTile>(find.ancestor(
              of: find.text('Tools & Reference'),
              matching: find.byType(ExpansionTile)))
          .controller!;
      final logoSizeBeforePush =
          tester.getSize(find.byKey(const ValueKey('main-menu-logo-frame')));
      expect(toolsController.isExpanded, isTrue, reason: 'Section starts open');
      await tester.tap(find.text('Power Hub Solver'));
      await tester.pump();
      expect(toolsController.isExpanded, isTrue,
          reason:
              'Do not collapse the outgoing menu while it is still sliding away');
      expect(tester.getSize(find.byKey(const ValueKey('main-menu-logo-frame'))),
          logoSizeBeforePush);
      await tester.pump(const Duration(seconds: 1));
      expect(toolsController.isExpanded, isFalse);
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

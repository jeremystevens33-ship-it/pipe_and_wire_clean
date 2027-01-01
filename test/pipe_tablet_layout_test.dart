import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/src/google_fonts_base.dart' as fonts;
import 'package:pipe_and_wire_clean/home_screen.dart';
import 'package:pipe_and_wire_clean/pipe_and_box_fill.dart';

class _LogoFontManifest implements AssetManifest {
  @override
  List<String> listAssets() => ['test/Orbitron-Bold.ttf'];
  @override
  List<AssetMetadata>? getAssetVariants(String key) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ByteData font;
  setUpAll(() async {
    font = await rootBundle.load('fonts/MaterialIcons-Regular.otf');
  });
  for (final size in const [
    Size(390, 844),
    Size(432, 960),
    Size(599, 900),
    Size(600, 800),
    Size(820, 1180),
    Size(1024, 1366),
    Size(1032, 1376),
    Size(1180, 820),
  ]) {
    testWidgets('Opening artwork and fill panels at $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final tablet = size.shortestSide >= 600;
      final padding = tablet
          ? const EdgeInsets.only(top: 24, bottom: 20)
          : const EdgeInsets.only(top: 47, bottom: 34);

      Widget app(Widget home) => MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(padding: padding),
              child: child!,
            ),
            home: home,
          );

      // Load the real logo before substituting an offline font for Orbitron.
      await tester.pumpWidget(app(const Scaffold()));
      await tester.runAsync(() => precacheImage(
            const AssetImage('assets/images/logo/pw_pipes.png'),
            tester.element(find.byType(Scaffold)),
          ));
      final messenger = tester.binding.defaultBinaryMessenger;
      fonts.assetManifest = _LogoFontManifest();
      messenger.setMockMessageHandler('flutter/assets', (_) async => font);
      addTearDown(() {
        fonts.assetManifest = null;
        fonts.clearCache();
        messenger.setMockMessageHandler('flutter/assets', null);
      });
      await tester.pumpWidget(app(const HomeScreen()));
      await tester.pump();
      messenger.setMockMessageHandler('flutter/assets', null);
      final image = find.byType(Image);
      final logo = Rect.fromPoints(
        tester.getTopLeft(image),
        tester.getBottomRight(image),
      );
      if (tablet) {
        expect(logo.left, greaterThan(20));
        expect(logo.right, lessThan(size.width - 20));
        expect(
            logo.top,
            greaterThan(
                padding.top + (size.height - padding.vertical) * .18 + 30));
        expect(logo.bottom,
            lessThan(tester.getTopLeft(find.text('Enter')).dy - 15));
        expect(logo.center.dx, closeTo(size.width / 2, .01));
      } else {
        expect(logo.left, closeTo(-.135 * size.width, .01));
        expect(logo.top, closeTo(.33 * size.height, .01));
        expect(logo.width, closeTo(1.25 * 1.05 * size.width, .01));
      }

      await tester.pumpWidget(app(const PipeAndBoxFill()));
      await tester.pump();
      final panel = tester.getRect(find.byType(PulsingGlowBorder).first);
      expect(panel.width,
          closeTo((tablet ? size.width.clamp(0, 640) : size.width) - 8, .01));
      if (tablet) expect(panel.height, lessThanOrEqualTo(820));
      final pipe =
          find.byWidgetPredicate((w) => w is Hero && w.tag == 'pipe-hero');
      await tester.tap(pipe);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      final percent = find.byKey(const ValueKey('pipe-dashboard-fill-percent'));
      final ring = tester.getRect(find.ancestor(
        of: percent,
        matching: find.byType(PulsingGlowBorder),
      ));
      final back = find.byKey(const ValueKey('pipe-dashboard-return'));
      if (tablet) {
        expect(ring.width, lessThanOrEqualTo(620));
        expect(ring.width, closeTo(ring.height, .01));
        expect(ring.bottom, lessThan(tester.getTopLeft(back).dy));
        expect(tester.getBottomRight(percent).dy, lessThan(ring.bottom));
      } else {
        expect(ring.width, closeTo(size.width, .01));
      }
      await tester.tap(back);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.text('Pipe Dashboard'), findsNothing);
    });
  }
}

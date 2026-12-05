import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/src/google_fonts_base.dart' as font_test;
import 'package:pipe_and_wire_clean/angle_finder_screen.dart';

class _TestFontManifest implements AssetManifest {
  @override
  List<String> listAssets() => ['test/Orbitron-Bold.ttf'];
  @override
  List<AssetMetadata>? getAssetVariants(String key) => null;
}

void main() {
  testWidgets(
      'leaving Angle Finder restores portrait without enabling landscape',
      (t) async {
    final calls = <List<dynamic>>[];
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemChrome.setPreferredOrientations') {
        calls.add(List<dynamic>.from(call.arguments as List));
      }
      return null;
    });
    for (final name in ['method', 'accelerometer']) {
      messenger.setMockMethodCallHandler(
          MethodChannel('dev.fluttercommunity.plus/sensors/$name'),
          (_) async => null);
    }
    // Supply a bundled test font, avoiding network/cache dependencies.
    final font = await rootBundle.load('fonts/MaterialIcons-Regular.otf');
    font_test.assetManifest = _TestFontManifest();
    messenger.setMockMessageHandler('flutter/assets', (_) async => font);
    addTearDown(() {
      font_test.assetManifest = null;
      font_test.clearCache();
      messenger.setMockMessageHandler('flutter/assets', null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      for (final name in ['method', 'accelerometer']) {
        messenger.setMockMethodCallHandler(
            MethodChannel('dev.fluttercommunity.plus/sensors/$name'), null);
      }
    });
    t.view.physicalSize = const Size(430, 932);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
                padding: const EdgeInsets.only(top: 47, bottom: 34),
                viewPadding: const EdgeInsets.only(top: 47, bottom: 34)),
            child: child!),
        home: const AngleFinderScreen()));
    await t.pump();
    expect(t.getBottomRight(find.byKey(const ValueKey('angle-frame'))).dy,
        lessThanOrEqualTo(932 - 34));
    t.view.physicalSize = const Size(320, 568);
    await t.pump();
    expect(t.getBottomRight(find.byKey(const ValueKey('angle-frame'))).dy,
        lessThanOrEqualTo(568 - 34));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump();
    expect(calls.first, ['DeviceOrientation.portraitUp']);
    expect(calls.last,
        ['DeviceOrientation.portraitUp', 'DeviceOrientation.portraitDown']);
    expect(calls.expand((c) => c),
        isNot(contains('DeviceOrientation.landscapeLeft')));
    expect(calls.expand((c) => c),
        isNot(contains('DeviceOrientation.landscapeRight')));
    expect(t.takeException(), isNull);
  });
}

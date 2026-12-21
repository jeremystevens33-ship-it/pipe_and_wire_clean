import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A store-reported update. Debug builds and offline phones may have no result.
class AppUpdateNotice {
  const AppUpdateNotice(this.version, this.url);

  final String version;
  final Uri url;

  static const _channel = MethodChannel('pipe_and_wire/updates');
  static const _appleId = String.fromEnvironment('PW_APP_STORE_ID');

  static bool isNewer(String available, String installed) {
    final valid = RegExp(r'^\d+(\.\d+)*$');
    if (!valid.hasMatch(available) || !valid.hasMatch(installed)) return false;
    final next = available.split('.').map(int.parse).toList();
    final current = installed.split('.').map(int.parse).toList();
    for (var i = 0; i < next.length || i < current.length; i++) {
      final a = i < next.length ? next[i] : 0;
      final b = i < current.length ? current[i] : 0;
      if (a != b) return a > b;
    }
    return false;
  }

  static Future<AppUpdateNotice?> check() async {
    if (kIsWeb) return null;
    if (!Platform.isAndroid && !Platform.isIOS) {
      return null;
    }
    if (Platform.isIOS && !RegExp(r'^\d+$').hasMatch(_appleId)) return null;
    try {
      final data = await _channel
          .invokeMapMethod<String, String>('check')
          .timeout(const Duration(seconds: 8));
      if (data == null) return null;
      if (Platform.isAndroid) {
        final url = Uri.tryParse(data['url'] ?? '');
        final version = data['version'];
        if (url == null ||
            url.scheme != 'https' ||
            url.host != 'play.google.com' ||
            version == null) return null;
        return AppUpdateNotice(version, url);
      }
      final installed = data['version'];
      final bundle = data['bundleId'];
      if (installed == null || bundle == null || bundle.isEmpty) return null;
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 5);
      try {
        final country = PlatformDispatcher.instance.locale.countryCode ?? 'US';
        final request = await client
            .getUrl(Uri.https('itunes.apple.com', '/lookup', {
              'id': _appleId,
              'country': country,
              'entity': 'software',
            }))
            .timeout(const Duration(seconds: 6));
        final response =
            await request.close().timeout(const Duration(seconds: 6));
        if (response.statusCode != 200) return null;
        final json = jsonDecode(await response
            .transform(utf8.decoder)
            .join()
            .timeout(const Duration(seconds: 6)));
        for (final item in json['results'] as List) {
          if (item['bundleId'] != bundle || item['version'] is! String)
            continue;
          final latest = item['version'] as String;
          if (isNewer(latest, installed)) {
            return AppUpdateNotice(
                latest, Uri.https('apps.apple.com', '/app/id$_appleId'));
          }
        }
        return null;
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      // Store checks are advisory and must never block local calculations.
      return null;
    }
  }
}

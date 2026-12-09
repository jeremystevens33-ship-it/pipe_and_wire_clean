import 'package:flutter/services.dart';

/// Opens the phone's share sheet. The user chooses the app and recipient.
class AppShare {
  static const _channel = MethodChannel('pipe_and_wire/share');

  static void onIncomingFile(Future<void> Function()? handler) =>
      _channel.setMethodCallHandler(handler == null
          ? null
          : (call) async {
              if (call.method == 'incomingFileAvailable') await handler();
            });

  static Future<Map<String, dynamic>?> takeIncomingFile() async {
    final value =
        await _channel.invokeMapMethod<String, dynamic>('takeIncomingFile');
    return value;
  }

  static Future<void> text({required String title, required String text}) =>
      _channel.invokeMethod<void>('shareText', {'title': title, 'text': text});

  static Future<void> file(
          {required String filename, required String contents}) =>
      _channel.invokeMethod<void>(
          'shareFile', {'filename': filename, 'text': contents});

  static Future<String?> openFile() =>
      _channel.invokeMethod<String>('openFile');

  static Future<void> pdf(
          {required String filename, required Uint8List bytes}) =>
      _channel.invokeMethod<void>(
          'sharePdf', {'filename': filename, 'bytes': bytes});
}

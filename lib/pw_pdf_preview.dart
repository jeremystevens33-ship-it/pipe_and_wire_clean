import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import 'app_share.dart';

class PwPdfPreview extends StatelessWidget {
  const PwPdfPreview(
      {super.key,
      required this.bytes,
      required this.filename,
      this.pageFormat = PdfPageFormat.letter,
      this.closeKey,
      this.doneKey});
  final Uint8List bytes;
  final String filename;
  final PdfPageFormat pageFormat;
  final Key? closeKey, doneKey;

  Future<void> _sharePdf(BuildContext context) async {
    try {
      await AppShare.pdf(filename: filename, bytes: bytes);
    } on PlatformException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error.message ?? 'Sharing could not finish.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          leading: IconButton(
              key: closeKey,
              tooltip: 'Back to tool',
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context)),
          title: const Text('Print / Share PDF'),
          actions: [
            TextButton(
                key: doneKey,
                onPressed: () => Navigator.pop(context),
                child: const Text('Done'))
          ]),
      body: PdfPreview(
          build: (_) async => bytes,
          pdfFileName: filename,
          initialPageFormat: pageFormat,
          canChangePageFormat: false,
          canChangeOrientation: false,
          canDebug: false,
          allowPrinting: true,
          allowSharing: defaultTargetPlatform != TargetPlatform.iOS || kIsWeb,
          actions: !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
              ? [
                  PdfPreviewAction(
                    icon: const Tooltip(
                      message: 'Share PDF',
                      child: Icon(Icons.ios_share),
                    ),
                    onPressed: (context, _, __) => _sharePdf(context),
                  ),
                ]
              : null));
}

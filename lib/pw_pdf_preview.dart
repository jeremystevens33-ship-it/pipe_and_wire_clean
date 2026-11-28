import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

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
          allowSharing: true));
}

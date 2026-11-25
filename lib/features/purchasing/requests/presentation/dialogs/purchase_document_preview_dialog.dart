import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/core/exceptions/app_exception.dart';

class PurchaseDocumentPreviewDialog extends StatelessWidget {
  const PurchaseDocumentPreviewDialog({
    required this.document,
    required this.title,
    required this.sourceName,
    this.onDownload,
    this.onPrint,
    super.key,
  });

  final BinaryResponse document;
  final String title;
  final String sourceName;
  final VoidCallback? onDownload;
  final VoidCallback? onPrint;

  bool get isPdf =>
      document.contentType?.toLowerCase().split(';').first.trim() ==
          'application/pdf' ||
      (document.contentDisposition?.toLowerCase().contains('.pdf') ?? false);

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(title),
    content: SizedBox(
      width: 900,
      height: 650,
      child: isPdf
          ? PdfViewer.data(
              document.bytes,
              sourceName: sourceName,
              params: PdfViewerParams(
                loadingBannerBuilder: (context, bytesDownloaded, totalBytes) =>
                    const Center(child: CircularProgressIndicator()),
                errorBannerBuilder: (context, error, stackTrace, documentRef) =>
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'PDF tidak dapat ditampilkan.\n${describeException(error)}',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
              ),
            )
          : Image.memory(
              document.bytes,
              fit: BoxFit.contain,
              errorBuilder: (_, error, stackTrace) => const Center(
                child: Text('Format dokumen tidak dapat ditampilkan.'),
              ),
            ),
    ),
    actions: [
      if (onDownload != null)
        OutlinedButton.icon(
          onPressed: onDownload,
          icon: const Icon(Icons.download_outlined),
          label: const Text('Download'),
        ),
      if (onPrint != null)
        OutlinedButton.icon(
          onPressed: onPrint,
          icon: const Icon(Icons.print_outlined),
          label: const Text('Print'),
        ),
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Tutup'),
      ),
    ],
  );
}

bool isPdfDocument(BinaryResponse document) {
  final mime = document.contentType?.toLowerCase().split(';').first.trim();
  return mime == 'application/pdf' ||
      (document.contentDisposition?.toLowerCase().contains('.pdf') ?? false) ||
      hasPdfSignature(document);
}

bool hasPdfSignature(BinaryResponse document) {
  final bytes = document.bytes;
  return bytes.length >= 5 && String.fromCharCodes(bytes.take(5)) == '%PDF-';
}

String documentFilename(BinaryResponse response, String fallback) {
  final disposition = response.contentDisposition;
  final match = disposition == null
      ? null
      : RegExp(
          r'''filename\s*=\s*(?:"([^"]+)"|([^;]+))''',
          caseSensitive: false,
        ).firstMatch(disposition);
  final candidate = match?.group(1) ?? match?.group(2);
  final name = candidate?.trim();
  if (name == null || name.isEmpty) return fallback;
  final safe = name.replaceAll(RegExp(r'''[\\/:*?"<>|\x00-\x1F]'''), '_');
  return safe.isEmpty ? fallback : safe;
}

String documentFallbackFilename(String type, String? contentType) {
  final mime = contentType?.toLowerCase().split(';').first.trim();
  final extension = mime == 'application/pdf'
      ? 'pdf'
      : mime == 'image/png'
      ? 'png'
      : 'jpg';
  return '$type.$extension';
}

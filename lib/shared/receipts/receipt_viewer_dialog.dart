import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:powergym_desktop/shared/receipts/models/receipt_data.dart';
import 'package:powergym_desktop/shared/receipts/receipt_esc_pos_renderer.dart';
import 'package:powergym_desktop/shared/receipts/transaction_print_service.dart';
import 'package:powergym_desktop/shared/receipts/transaction_receipt_document.dart';
import 'package:powergym_desktop/shared/widgets/feedback_dialog.dart';

class ReceiptViewerDialog extends StatelessWidget {
  const ReceiptViewerDialog({
    required this.document,
    required this.receiptData,
    required this.title,
    required this.filename,
    super.key,
  });

  final TransactionReceiptDocument document;
  final ReceiptData receiptData;
  final String title;
  final String filename;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(title),
    content: SizedBox(
      width: 320,
      height: 520,
      child: PdfViewer.data(document.pdfBytes, sourceName: filename),
    ),
    actions: [
      FilledButton.icon(
        onPressed: () => _print(context),
        icon: const Icon(Icons.print_outlined),
        label: const Text('Cetak'),
      ),
      OutlinedButton.icon(
        onPressed: () => _download(context),
        icon: const Icon(Icons.download_outlined),
        label: const Text('Unduh PDF'),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Tutup'),
      ),
    ],
  );

  Future<void> _print(BuildContext context) async {
    try {
      final bytes = await ReceiptEscPosRenderer.render(receiptData);
      final result = await TransactionPrintService.printEscPosReceipt(bytes);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message ?? result.status.name)),
        );
      }
    } catch (error) {
      if (context.mounted) {
        await AppFeedback.showException(
          context,
          title: 'Cetak Nota Gagal',
          error: error,
        );
      }
    }
  }

  Future<void> _download(BuildContext context) async {
    try {
      final saved = await FilePicker.saveFile(
        fileName: '$filename.pdf',
        bytes: document.pdfBytes,
        mimeType: 'application/pdf',
        dialogTitle: 'Simpan nota sebagai PDF',
      );
      if (!context.mounted || saved == null) return;
      await AppFeedback.showSuccess(
        context,
        title: 'Nota Tersimpan',
        message: 'Nota berhasil disimpan sebagai PDF.',
      );
    } catch (error) {
      if (context.mounted) {
        await AppFeedback.showException(
          context,
          title: 'Unduh Nota Gagal',
          error: error,
        );
      }
    }
  }
}

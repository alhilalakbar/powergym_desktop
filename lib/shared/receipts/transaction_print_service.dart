import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'package:powergym_desktop/shared/receipts/transaction_receipt_document.dart';
import 'package:powergym_desktop/shared/receipts/receipt_printer_config.dart';
import 'package:powergym_desktop/shared/receipts/models/receipt_data.dart';
import 'package:powergym_desktop/shared/receipts/receipt_esc_pos_renderer.dart';

abstract interface class ReceiptProcessRunner {
  Future<ProcessResult> run(String executable, List<String> arguments);
}

class IoReceiptProcessRunner implements ReceiptProcessRunner {
  const IoReceiptProcessRunner();

  @override
  Future<ProcessResult> run(String executable, List<String> arguments) =>
      Process.run(executable, arguments);
}

enum ReceiptPrintJobStatus {
  submittedToCups,
  queueNotFound,
  queueDisabled,
  queueNotAccepting,
  cupsUnavailable,
  jobRejected,
  invalidPayload,
}

class ReceiptPrintResult {
  const ReceiptPrintResult(this.status, [this.message]);

  final ReceiptPrintJobStatus status;
  final String? message;
}

class TransactionPrintService {
  static const _channel = MethodChannel('powergym/printer');

  static Future<String> printPdfBytes(
    Uint8List bytes, {
    required String filename,
  }) async {
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$filename.pdf');
    await file.writeAsBytes(bytes, flush: true);
    try {
      if (Platform.isLinux) {
        final result = await Process.run('lp', [file.path]);
        if (result.exitCode != 0) {
          throw StateError('${result.stderr}'.trim());
        }
        return 'Print job diterima CUPS.';
      }
      if (Platform.isWindows) {
        final accepted = await _channel.invokeMethod<Object?>('printPdf', {
          'bytes': bytes,
        });
        if (accepted == true) return 'Print job dikirim ke printer.';
        throw StateError('Printer menolak print job.');
      }
      throw StateError('Platform tidak didukung.');
    } finally {
      try {
        await file.delete();
      } catch (_) {}
    }
  }

  static Future<String> printDocument(
    TransactionReceiptDocument document, {
    required String filename,
  }) => printPdfBytes(document.pdfBytes, filename: filename);

  static Future<ReceiptPrintResult> printEscPosReceipt(
    Uint8List bytes, {
    ReceiptProcessRunner? processRunner,
    Directory? temporaryDirectory,
  }) async {
    const queueName = ReceiptPrinterConfig.rawQueueName;
    if (bytes.isEmpty || !_looksLikeEscPos(bytes)) {
      return const ReceiptPrintResult(
        ReceiptPrintJobStatus.invalidPayload,
        'Payload ESC/POS tidak valid.',
      );
    }
    if (queueName.trim().isEmpty) {
      return const ReceiptPrintResult(
        ReceiptPrintJobStatus.queueNotFound,
        'Nama queue Raw belum dikonfigurasi.',
      );
    }

    final runner = processRunner ?? const IoReceiptProcessRunner();
    final directory = temporaryDirectory ?? await getTemporaryDirectory();
    final file = File(
      '${directory.path}/receipt-${DateTime.now().microsecondsSinceEpoch}.bin',
    );
    try {
      final queueStatus = await _validateQueue(queueName, runner);
      if (queueStatus != null) return queueStatus;
      await file.writeAsBytes(bytes, flush: true);
      final result = await runner.run('lp', [
        '-d',
        queueName,
        '-o',
        'job-sheets=none',
        '-t',
        'Power Gym ESC/POS Receipt',
        file.path,
      ]);
      if (result.exitCode == 0) {
        return const ReceiptPrintResult(
          ReceiptPrintJobStatus.submittedToCups,
          'Print job ESC/POS diterima CUPS.',
        );
      }
      return ReceiptPrintResult(
        ReceiptPrintJobStatus.jobRejected,
        '${result.stderr}'.trim(),
      );
    } on ProcessException catch (error) {
      return ReceiptPrintResult(
        ReceiptPrintJobStatus.cupsUnavailable,
        error.message,
      );
    } finally {
      try {
        await file.delete();
      } catch (_) {}
    }
  }

  static Future<ReceiptPrintResult> printReceiptData(
    ReceiptData data, {
    int paperWidthMm = ReceiptPrinterConfig.paperWidthMm,
    String? copyLabel,
  }) async {
    final bytes = await ReceiptEscPosRenderer.render(
      data,
      copyLabel: copyLabel,
    );
    return printEscPosReceipt(bytes);
  }

  static Future<ReceiptPrintResult?> _validateQueue(
    String queueName,
    ReceiptProcessRunner runner,
  ) async {
    ProcessResult status;
    try {
      status = await runner.run('lpstat', ['-p', queueName]);
    } on ProcessException catch (error) {
      return ReceiptPrintResult(
        ReceiptPrintJobStatus.cupsUnavailable,
        error.message,
      );
    }
    final output = '${status.stdout} ${status.stderr}';
    if (status.exitCode != 0 || !output.contains('printer $queueName')) {
      return const ReceiptPrintResult(
        ReceiptPrintJobStatus.queueNotFound,
        'Queue Raw POWER-GYM-RECEIPT tidak ditemukan.',
      );
    }
    if (output.contains('disabled')) {
      return const ReceiptPrintResult(
        ReceiptPrintJobStatus.queueDisabled,
        'Queue Raw dinonaktifkan oleh CUPS.',
      );
    }

    ProcessResult accepting;
    try {
      accepting = await runner.run('lpstat', ['-a', queueName]);
    } on ProcessException catch (error) {
      return ReceiptPrintResult(
        ReceiptPrintJobStatus.cupsUnavailable,
        error.message,
      );
    }
    final acceptingOutput = '${accepting.stdout} ${accepting.stderr}';
    if (accepting.exitCode != 0 ||
        !acceptingOutput.contains('accepting requests')) {
      return const ReceiptPrintResult(
        ReceiptPrintJobStatus.queueNotAccepting,
        'Queue Raw tidak menerima pekerjaan.',
      );
    }
    return null;
  }

  static bool _looksLikeEscPos(Uint8List bytes) =>
      bytes.length >= 2 && bytes[0] == 0x1B && bytes[1] == 0x40;
}

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:powergym_desktop/features/visits/data/models/visit_models.dart';
import 'package:powergym_desktop/shared/receipts/models/receipt_data.dart';
import 'package:powergym_desktop/shared/receipts/transaction_print_service.dart';

abstract interface class VisitPrintService {
  Future<PrintJobResult> print(VisitModel visit, {bool reprint = false});

  Future<List<String>> printers();

  Future<String?> defaultPrinter();

  Future<void> testPrint({String? printer});
}

enum PrintJobStatus { submitted, unavailable, rejected, unknown }

class PrintJobResult {
  const PrintJobResult(this.status, [this.message]);
  final PrintJobStatus status;
  final String? message;
}

class SystemVisitPrintService implements VisitPrintService {
  SystemVisitPrintService({this.paperWidthMm = 58});
  final int paperWidthMm;
  static const _channel = MethodChannel('powergym/printer');

  @override
  Future<PrintJobResult> print(VisitModel visit, {bool reprint = false}) async {
    final result = await TransactionPrintService.printReceiptData(
      receiptDataFromVisit(visit),
      paperWidthMm: paperWidthMm,
      copyLabel: reprint ? 'CETAK ULANG' : null,
    );
    return PrintJobResult(switch (result.status) {
      ReceiptPrintJobStatus.submittedToCups => PrintJobStatus.submitted,
      ReceiptPrintJobStatus.jobRejected => PrintJobStatus.rejected,
      _ => PrintJobStatus.unavailable,
    }, result.message);
  }

  @override
  Future<List<String>> printers() async {
    if (Platform.isLinux) {
      final result = await Process.run('lpstat', ['-p']);
      return '${result.stdout}'
          .split('\n')
          .where((line) => line.startsWith('printer '))
          .map((line) => line.split(' ')[1])
          .toList();
    }
    if (Platform.isWindows) {
      final value = await _channel.invokeMethod<List<Object?>>('printers');
      return (value ?? const []).cast<String>();
    }
    return const [];
  }

  @override
  Future<String?> defaultPrinter() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getString('visit_printer_name');
    if (saved != null && saved.isNotEmpty) return saved;
    if (Platform.isLinux) {
      final result = await Process.run('lpstat', ['-d']);
      final line = '${result.stdout}'.trim();
      return line.contains(':') ? line.split(':').last.trim() : null;
    }
    if (Platform.isWindows) {
      return _channel.invokeMethod<String?>('defaultPrinter');
    }
    return null;
  }

  @override
  Future<void> testPrint({String? printer}) async {
    final visit = VisitModel(
      id: 0,
      code: 'TEST-PRINT',
      visitedAt: DateTime.now().toIso8601String(),
      fee: '0.00',
      method: 'tunai',
      status: 'berhasil',
      operatorName: 'Power Gym',
    );
    await print(visit);
  }
}

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:powergym_desktop/features/visits/data/models/visit_models.dart';
import 'package:powergym_desktop/features/visits/presentation/receipts/visit_receipt_document.dart';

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
    final document = await VisitReceiptDocument.fromVisit(
      visit,
      paperWidthMm: paperWidthMm,
      copyLabel: reprint ? 'CETAK ULANG' : null,
    );
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/visit-${visit.id}.pdf');
    await file.writeAsBytes(document.pdfBytes, flush: true);
    try {
      if (Platform.isLinux) {
        final printer = await _selectedPrinter();
        final args = <String>['-o', 'media=Custom.${paperWidthMm}x200mm'];
        if (printer != null && printer.isNotEmpty) {
          args.insertAll(0, ['-d', printer]);
        }
        args.add(file.path);
        final result = await Process.run('lp', args);
        if (result.exitCode == 0) {
          return const PrintJobResult(
            PrintJobStatus.submitted,
            'Print job diterima CUPS.',
          );
        }
        return PrintJobResult(
          PrintJobStatus.rejected,
          '${result.stderr}'.trim(),
        );
      }
      if (Platform.isWindows) {
        final response = await _channel.invokeMethod<Object?>('printPdf', {
          'bytes': document.pdfBytes,
          'printer': await _selectedPrinter(),
        });
        return response == true
            ? const PrintJobResult(
                PrintJobStatus.submitted,
                'Print job diserahkan ke Windows Print Spooler.',
              )
            : const PrintJobResult(
                PrintJobStatus.rejected,
                'Windows Print Spooler menolak print job.',
              );
      }
      return const PrintJobResult(
        PrintJobStatus.unavailable,
        'Platform tidak didukung.',
      );
    } on MissingPluginException {
      return const PrintJobResult(
        PrintJobStatus.unavailable,
        'Adapter printer Windows belum tersedia.',
      );
    } on ProcessException catch (error) {
      return PrintJobResult(PrintJobStatus.unavailable, error.message);
    } finally {
      try {
        await file.delete();
      } catch (_) {
        // Temporary cleanup failure must not change the print result.
      }
    }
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

  Future<String?> _selectedPrinter() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString('visit_printer_name') ?? defaultPrinter();
  }
}

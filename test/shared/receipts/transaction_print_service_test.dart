import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:powergym_desktop/shared/receipts/transaction_print_service.dart';

class FakeRunner implements ReceiptProcessRunner {
  FakeRunner(this.results, {this.defaultResult});

  final Map<String, ProcessResult> results;
  final ProcessResult? defaultResult;
  final calls = <({String executable, List<String> arguments})>[];

  @override
  Future<ProcessResult> run(String executable, List<String> arguments) async {
    calls.add((executable: executable, arguments: List.of(arguments)));
    final key = '$executable ${arguments.join(' ')}';
    return results[key] ??
        defaultResult ??
        ProcessResult(1, 1, '', 'missing fake result');
  }
}

ProcessResult ok() => ProcessResult(1, 0, 'ok', '');
ProcessResult failed() => ProcessResult(1, 1, '', 'rejected');

void main() {
  test('uses explicit POWER-GYM-RECEIPT queue and binary payload', () async {
    final runner = FakeRunner({
      'lpstat -p POWER-GYM-RECEIPT': ProcessResult(
        1,
        0,
        'printer POWER-GYM-RECEIPT is idle',
        '',
      ),
      'lpstat -a POWER-GYM-RECEIPT': ProcessResult(
        1,
        0,
        'POWER-GYM-RECEIPT accepting requests',
        '',
      ),
    }, defaultResult: ok());

    final result = await TransactionPrintService.printEscPosReceipt(
      Uint8List.fromList([0x1B, 0x40, 0x0A]),
      processRunner: runner,
      temporaryDirectory: Directory.systemTemp,
    );

    expect(result.status, ReceiptPrintJobStatus.submittedToCups);
    final lp = runner.calls.where((call) => call.executable == 'lp').single;
    expect(lp.arguments, containsAllInOrder(['-d', 'POWER-GYM-RECEIPT']));
    expect(lp.arguments.last, endsWith('.bin'));
    expect(lp.arguments, isNot(contains('DT-58D')));
  });

  test('returns queueNotFound without falling back', () async {
    final runner = FakeRunner({
      'lpstat -p POWER-GYM-RECEIPT': ProcessResult(1, 1, '', 'not found'),
    });

    final result = await TransactionPrintService.printEscPosReceipt(
      Uint8List.fromList([0x1B, 0x40]),
      processRunner: runner,
      temporaryDirectory: Directory.systemTemp,
    );

    expect(result.status, ReceiptPrintJobStatus.queueNotFound);
    expect(runner.calls.where((call) => call.executable == 'lp'), isEmpty);
  });

  test('maps disabled and non-accepting queues', () async {
    final disabled = FakeRunner({
      'lpstat -p POWER-GYM-RECEIPT': ProcessResult(
        1,
        0,
        'printer POWER-GYM-RECEIPT disabled',
        '',
      ),
    });
    final disabledResult = await TransactionPrintService.printEscPosReceipt(
      Uint8List.fromList([0x1B, 0x40]),
      processRunner: disabled,
      temporaryDirectory: Directory.systemTemp,
    );
    expect(disabledResult.status, ReceiptPrintJobStatus.queueDisabled);

    final notAccepting = FakeRunner({
      'lpstat -p POWER-GYM-RECEIPT': ProcessResult(
        1,
        0,
        'printer POWER-GYM-RECEIPT is idle',
        '',
      ),
      'lpstat -a POWER-GYM-RECEIPT': ProcessResult(1, 0, 'not accepting', ''),
    });
    final notAcceptingResult = await TransactionPrintService.printEscPosReceipt(
      Uint8List.fromList([0x1B, 0x40]),
      processRunner: notAccepting,
      temporaryDirectory: Directory.systemTemp,
    );
    expect(notAcceptingResult.status, ReceiptPrintJobStatus.queueNotAccepting);
  });

  test('rejects non-ESC/POS payload before invoking CUPS', () async {
    final runner = FakeRunner({});
    final result = await TransactionPrintService.printEscPosReceipt(
      Uint8List.fromList('%PDF-1.7'.codeUnits),
      processRunner: runner,
      temporaryDirectory: Directory.systemTemp,
    );

    expect(result.status, ReceiptPrintJobStatus.invalidPayload);
    expect(runner.calls, isEmpty);
  });

  test('maps a rejected lp job', () async {
    final runner = FakeRunner({
      'lpstat -p POWER-GYM-RECEIPT': ProcessResult(
        1,
        0,
        'printer POWER-GYM-RECEIPT is idle',
        '',
      ),
      'lpstat -a POWER-GYM-RECEIPT': ProcessResult(
        1,
        0,
        'POWER-GYM-RECEIPT accepting requests',
        '',
      ),
    }, defaultResult: failed());
    // The fake has no dynamic result for the generated .bin path, so lp is
    // intentionally mapped to the default failed result.
    final result = await TransactionPrintService.printEscPosReceipt(
      Uint8List.fromList([0x1B, 0x40]),
      processRunner: runner,
      temporaryDirectory: Directory.systemTemp,
    );
    expect(result.status, ReceiptPrintJobStatus.jobRejected);
  });
}

import 'package:flutter/material.dart';

import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/core/formatters/currency_formatter.dart';
import 'package:powergym_desktop/shared/receipts/models/receipt_data.dart';

class VisitReceipt extends StatelessWidget {
  const VisitReceipt({required this.data, super.key});

  final ReceiptData data;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    child: SizedBox(
      width: 219,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: DefaultTextStyle(
          style: const TextStyle(
            color: Colors.black,
            fontFamily: 'monospace',
            fontSize: 11,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'POWER GYM',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const Text(
                'BUKTI PEMBAYARAN VISIT',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const Divider(color: Colors.black),
              _row('Kode', data.transactionCode),
              _row('Tanggal', formatApiDateTime(data.transactionDate)),
              _row('Biaya', formatRupiahValue(data.totalAmount)),
              _row('Metode', _methodLabel),
              _row('Status', _statusLabel),
              if (data.successfulAt != null)
                _row('Berhasil', formatApiDateTime(data.successfulAt)),
              const Divider(color: Colors.black),
              Text(
                data.paymentStatus == ReceiptPaymentStatus.successful
                    ? 'Terima kasih.'
                    : _statusLabel,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  String get _statusLabel => switch (data.paymentStatus) {
    ReceiptPaymentStatus.successful => 'BERHASIL',
    ReceiptPaymentStatus.cancelled => 'DIBATALKAN',
    ReceiptPaymentStatus.pending => 'BELUM DIBAYAR',
    ReceiptPaymentStatus.unknown => 'STATUS TIDAK DIKETAHUI',
  };

  String get _methodLabel => switch (data.paymentMethod) {
    ReceiptPaymentMethod.cash => 'TUNAI',
    ReceiptPaymentMethod.qris => 'QRIS',
    ReceiptPaymentMethod.unknown => 'TIDAK DIKETAHUI',
  };

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 62, child: Text('$label:')),
        Expanded(child: Text(value, textAlign: TextAlign.right)),
      ],
    ),
  );
}

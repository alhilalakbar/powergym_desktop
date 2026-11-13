import 'package:flutter/material.dart';

import '../../../core/formatters/currency_formatter.dart';
import '../../../core/formatters/date_time_formatter.dart';
import '../data/visit_models.dart';

class VisitReceipt extends StatelessWidget {
  const VisitReceipt({required this.visit, super.key});

  final VisitModel visit;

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
              _row('Kode', visit.code),
              _row('Tanggal', formatApiDateTime(visit.visitedAt)),
              _row('Biaya', formatRupiahValue(visit.fee)),
              _row('Metode', visit.method.toUpperCase()),
              _row('Status', _statusLabel),
              if (visit.paidAt != null)
                _row('Berhasil', formatApiDateTime(visit.paidAt)),
              _row('Operator', visit.operatorName ?? '—'),
              const Divider(color: Colors.black),
              Text(
                visit.status == 'berhasil' ? 'Terima kasih.' : 'BELUM DIBAYAR',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  String get _statusLabel => switch (visit.status) {
    'berhasil' => 'BERHASIL',
    'dibatalkan' => 'DIBATALKAN',
    _ => 'BELUM DIBAYAR',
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

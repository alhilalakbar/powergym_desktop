import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/formatters/currency_formatter.dart';
import '../../../core/formatters/date_time_formatter.dart';
import '../data/visit_models.dart';

class VisitReceiptDocument {
  const VisitReceiptDocument({required this.pdfBytes, required this.widthMm});
  final Uint8List pdfBytes;
  final int widthMm;

  static Future<VisitReceiptDocument> fromVisit(
    VisitModel visit, {
    int paperWidthMm = 58,
    String? copyLabel,
  }) async {
    final width = paperWidthMm == 80 ? 80 : 58;
    final pageWidth = width == 80 ? 226.77 : 164.41;
    final pdf = pw.Document();
    final status = visit.status == 'berhasil'
        ? 'BERHASIL'
        : visit.status == 'dibatalkan'
        ? 'DIBATALKAN'
        : 'BELUM DIBAYAR';
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(pageWidth, double.infinity, marginAll: 10),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Text(
              'POWER GYM',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              copyLabel ?? 'BUKTI PEMBAYARAN VISIT',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.Divider(),
            _row('Kode', visit.code),
            _row('Tanggal', formatApiDateTime(visit.visitedAt)),
            _row('Biaya', formatRupiahValue(visit.fee)),
            _row('Metode', visit.method.toUpperCase()),
            _row('Status', status),
            if (visit.paidAt != null)
              _row('Berhasil', formatApiDateTime(visit.paidAt)),
            _row('Operator', visit.operatorName ?? '—'),
            pw.Divider(),
            pw.Text(
              status == 'BERHASIL' ? 'Terima kasih.' : status,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
      ),
    );
    return VisitReceiptDocument(
      pdfBytes: Uint8List.fromList(await pdf.save()),
      widthMm: width,
    );
  }

  static pw.Widget _row(String label, String value) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2),
    child: pw.Row(
      children: [
        pw.SizedBox(width: 55, child: pw.Text('$label:')),
        pw.Expanded(child: pw.Text(value, textAlign: pw.TextAlign.right)),
      ],
    ),
  );
}

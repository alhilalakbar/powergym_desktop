import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:powergym_desktop/core/formatters/currency_formatter.dart';
import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/features/visits/data/models/visit_models.dart';
import 'package:powergym_desktop/shared/receipts/models/receipt_data.dart';
import 'package:powergym_desktop/shared/receipts/receipt_layout_metrics.dart';

class VisitReceiptDocument {
  const VisitReceiptDocument({
    required this.pdfBytes,
    required this.widthMm,
    required this.heightPt,
  });
  final Uint8List pdfBytes;
  final int widthMm;
  final double heightPt;

  static Future<VisitReceiptDocument> fromVisit(
    VisitModel visit, {
    int paperWidthMm = 58,
    String? copyLabel,
  }) async {
    return fromReceiptData(
      receiptDataFromVisit(visit),
      paperWidthMm: paperWidthMm,
      copyLabel: copyLabel,
    );
  }

  static Future<VisitReceiptDocument> fromReceiptData(
    ReceiptData data, {
    int paperWidthMm = 58,
    String? copyLabel,
  }) async {
    final width = paperWidthMm == 80 ? 80 : 58;
    final pageWidth = width == 80 ? 226.77 : 164.41;
    final contentWidth = pageWidth - 20;
    final pdf = pw.Document();
    final status = _statusLabel(data.paymentStatus);
    final height = _pageHeight(data, contentWidth);
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(pageWidth, height, marginAll: 10),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Text(
              'POWER GYM',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              copyLabel ?? data.receiptTitle,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.Divider(),
            _row('Kode', data.transactionCode),
            _row('Tanggal', formatApiDateTime(data.transactionDate)),
            _row('Biaya', formatRupiahValue(data.totalAmount)),
            _row('Metode', _methodLabel(data.paymentMethod)),
            _row('Status', status),
            if (data.successfulAt != null)
              _row('Berhasil', formatApiDateTime(data.successfulAt)),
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
      heightPt: height,
    );
  }

  static double _pageHeight(ReceiptData data, double contentWidth) {
    final valueWidth = contentWidth - 55;
    var height = ReceiptLayoutMetrics.lineHeight(fontSize: 16);
    height += ReceiptLayoutMetrics.lineHeight(
      fontSize: ReceiptLayoutMetrics.titleFontSize,
      bold: true,
    );
    height += 12;
    height += _rowHeight('Kode', data.transactionCode, valueWidth);
    height += _rowHeight(
      'Tanggal',
      formatApiDateTime(data.transactionDate),
      valueWidth,
    );
    height += _rowHeight(
      'Biaya',
      formatRupiahValue(data.totalAmount),
      valueWidth,
    );
    height += _rowHeight(
      'Metode',
      _methodLabel(data.paymentMethod),
      valueWidth,
    );
    height += _rowHeight(
      'Status',
      _statusLabel(data.paymentStatus),
      valueWidth,
    );
    if (data.successfulAt != null) {
      height += _rowHeight(
        'Berhasil',
        formatApiDateTime(data.successfulAt),
        valueWidth,
      );
    }
    height += 12 + ReceiptLayoutMetrics.lineHeight() + 10;
    return height + 12;
  }

  static double _rowHeight(String label, String value, double valueWidth) {
    final labelLines = ReceiptLayoutMetrics.wrappedLineCount('$label:', 55);
    final valueLines = ReceiptLayoutMetrics.wrappedLineCount(value, valueWidth);
    final lines = labelLines > valueLines ? labelLines : valueLines;
    return lines * ReceiptLayoutMetrics.lineHeight() + 4;
  }

  static String _statusLabel(ReceiptPaymentStatus status) => switch (status) {
    ReceiptPaymentStatus.successful => 'BERHASIL',
    ReceiptPaymentStatus.cancelled => 'DIBATALKAN',
    ReceiptPaymentStatus.pending => 'BELUM DIBAYAR',
    ReceiptPaymentStatus.unknown => 'STATUS TIDAK DIKETAHUI',
  };

  static String _methodLabel(ReceiptPaymentMethod method) => switch (method) {
    ReceiptPaymentMethod.cash => 'TUNAI',
    ReceiptPaymentMethod.qris => 'QRIS',
    ReceiptPaymentMethod.unknown => 'TIDAK DIKETAHUI',
  };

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

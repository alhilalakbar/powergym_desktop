import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:powergym_desktop/core/formatters/currency_formatter.dart';
import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/shared/receipts/models/receipt_data.dart';
import 'package:powergym_desktop/shared/receipts/models/transaction_receipt_data.dart';
import 'package:powergym_desktop/shared/receipts/receipt_layout_metrics.dart';

class TransactionReceiptDocument {
  const TransactionReceiptDocument({
    required this.pdfBytes,
    required this.widthMm,
    required this.heightPt,
  });

  final Uint8List pdfBytes;
  final int widthMm;
  final double heightPt;

  static Future<TransactionReceiptDocument> fromData(
    TransactionReceiptData data, {
    int paperWidthMm = 58,
    String? copyLabel,
  }) async {
    return fromReceiptData(
      _legacyReceiptData(data),
      paperWidthMm: paperWidthMm,
      copyLabel: copyLabel,
    );
  }

  static Future<TransactionReceiptDocument> fromReceiptData(
    ReceiptData data, {
    int paperWidthMm = 58,
    String? copyLabel,
  }) async {
    final width = paperWidthMm == 80 ? 80 : 58;
    final pageWidth = width == 80 ? 226.77 : 164.41;
    final contentWidth = pageWidth - 20;
    final logoData = await rootBundle.load(
      'assets/images/power_gym_receipt_logo.png',
    );
    final logo = pw.MemoryImage(logoData.buffer.asUint8List());
    final pdf = pw.Document();
    final label = _statusLabel(data.paymentStatus);
    final height = _pageHeight(data, contentWidth);
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(pageWidth, height, marginAll: 10),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Center(
              child: pw.Image(
                logo,
                width: 76,
                height: 76,
                fit: pw.BoxFit.contain,
              ),
            ),
            pw.Text(
              copyLabel ?? data.receiptTitle,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.Divider(),
            _row('Kode', data.transactionCode),
            _row('Tanggal', formatApiDateTime(data.transactionDate)),
            if (data.memberName != null) _row('Member', data.memberName!),
            if (data.memberCode != null) _row('Kode member', data.memberCode!),
            if (data.operatorName != null) _row('Operator', data.operatorName!),
            if (data.membershipPackage != null)
              _row('Paket', data.membershipPackage!),
            if (data.membershipDuration != null &&
                data.membershipDurationUnit != null)
              _row(
                'Durasi',
                '${data.membershipDuration} ${_durationUnitLabel(data.membershipDurationUnit!)}',
              ),
            if (data.membershipPeriod != null)
              _row(
                'Periode',
                '${formatApiDate(data.membershipPeriod!.startDate)} - ${formatApiDate(data.membershipPeriod!.endDate)}',
              ),
            for (final line in data.transactionLines) ...[
              pw.SizedBox(height: 4),
              pw.Text(line.itemName),
              _itemRow(line),
            ],
            pw.Divider(),
            _row('Total', formatRupiahValue(data.totalAmount)),
            _row('Metode', _methodLabel(data.paymentMethod)),
            _row('Status', label),
            if (data.successfulAt != null)
              _row('Berhasil', formatApiDateTime(data.successfulAt)),
            pw.Divider(),
            pw.Text(
              label == 'BERHASIL' ? 'Terima kasih.' : label,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
      ),
    );
    return TransactionReceiptDocument(
      pdfBytes: Uint8List.fromList(await pdf.save()),
      widthMm: width,
      heightPt: height,
    );
  }

  static ReceiptData _legacyReceiptData(TransactionReceiptData data) =>
      ReceiptData(
        kind: ReceiptKind.sales,
        receiptTitle: data.title,
        transactionCode: data.code,
        transactionDate: data.date,
        successfulAt: null,
        paymentMethod: receiptPaymentMethodFromApi(data.method),
        paymentStatus: receiptPaymentStatusFromApi(data.status),
        totalAmount: data.total,
        memberName: data.member,
        memberCode: data.memberCode,
        membershipPackage: null,
        membershipDuration: data.duration,
        membershipDurationUnit: null,
        membershipPeriod:
            data.membershipStart == null && data.membershipEnd == null
            ? null
            : ReceiptMembershipPeriod(
                startDate: data.membershipStart,
                endDate: data.membershipEnd,
              ),
        transactionLines: data.lines
            .map(
              (line) => ReceiptLine(
                itemName: line.name,
                quantity: 1,
                unitPrice: line.quantity,
                subtotal: line.subtotal,
              ),
            )
            .toList(growable: false),
      );

  static double _pageHeight(ReceiptData data, double contentWidth) {
    final rowValueWidth = contentWidth - 55;
    var height = ReceiptLayoutMetrics.lineHeight(fontSize: 16);
    height += ReceiptLayoutMetrics.lineHeight(
      fontSize: ReceiptLayoutMetrics.titleFontSize,
      bold: true,
    );
    height += _dividerHeight;
    height += _rowHeight('Kode', data.transactionCode, rowValueWidth);
    height += _rowHeight(
      'Tanggal',
      formatApiDateTime(data.transactionDate),
      rowValueWidth,
    );
    if (data.memberName != null) {
      height += _rowHeight('Member', data.memberName!, rowValueWidth);
    }
    if (data.memberCode != null) {
      height += _rowHeight('Kode member', data.memberCode!, rowValueWidth);
    }

    if (data.operatorName != null) {
      height += _rowHeight('Operator', data.operatorName!, rowValueWidth);
    }
    if (data.membershipPackage != null) {
      height += _rowHeight('Paket', data.membershipPackage!, rowValueWidth);
    }
    if (data.membershipDuration != null &&
        data.membershipDurationUnit != null) {
      height += _rowHeight(
        'Durasi',
        '${data.membershipDuration} ${_durationUnitLabel(data.membershipDurationUnit!)}',
        rowValueWidth,
      );
    }
    if (data.membershipPeriod != null) {
      height += _rowHeight(
        'Periode',
        '${formatApiDate(data.membershipPeriod!.startDate)} - ${formatApiDate(data.membershipPeriod!.endDate)}',
        rowValueWidth,
      );
    }
    for (final line in data.transactionLines) {
      height +=
          _itemNamePadding +
          _wrappedHeight(line.itemName, contentWidth, bold: false);
      height += _wrappedHeight(
        '${line.quantity} x ${formatRupiahValue(line.unitPrice)}',
        contentWidth - _subtotalReserve,
      );
    }
    height += _dividerHeight;
    height += _rowHeight(
      'Total',
      formatRupiahValue(data.totalAmount),
      rowValueWidth,
    );
    height += _rowHeight(
      'Metode',
      _methodLabel(data.paymentMethod),
      rowValueWidth,
    );
    height += _rowHeight(
      'Status',
      _statusLabel(data.paymentStatus),
      rowValueWidth,
    );
    if (data.successfulAt != null) {
      height += _rowHeight(
        'Berhasil',
        formatApiDateTime(data.successfulAt),
        rowValueWidth,
      );
    }
    height += _dividerHeight + ReceiptLayoutMetrics.lineHeight() + 10;
    return height + _pageSafetyBuffer;
  }

  static const double _dividerHeight = 12;
  static const double _itemNamePadding = 4;
  static const double _subtotalReserve = 55;
  static const double _pageSafetyBuffer = 12;

  static double _rowHeight(String label, String value, double valueWidth) {
    final labelWidth = 55.0;
    final labelLines = ReceiptLayoutMetrics.wrappedLineCount(
      '$label:',
      labelWidth,
    );
    final valueLines = ReceiptLayoutMetrics.wrappedLineCount(value, valueWidth);
    return _maxLineCount(labelLines, valueLines) *
        ReceiptLayoutMetrics.lineHeight();
  }

  static double _wrappedHeight(
    String value,
    double width, {
    bool bold = false,
  }) =>
      ReceiptLayoutMetrics.wrappedLineCount(value, width, bold: bold) *
      ReceiptLayoutMetrics.lineHeight(bold: bold);

  static int _maxLineCount(int first, int second) =>
      first > second ? first : second;

  static pw.Widget _itemRow(ReceiptLine line) => pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Expanded(
        child: pw.Text(
          '${line.quantity} x ${formatRupiahValue(line.unitPrice)}',
        ),
      ),
      pw.SizedBox(width: 4),
      pw.Text(formatRupiahValue(line.subtotal), textAlign: pw.TextAlign.right),
    ],
  );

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

  static String _durationUnitLabel(MembershipDurationUnit unit) =>
      switch (unit) {
        MembershipDurationUnit.month => 'bulan',
      };

  static pw.Widget _row(String label, String value) => pw.Row(
    children: [
      pw.SizedBox(width: 55, child: pw.Text('$label:')),
      pw.Expanded(child: pw.Text(value, textAlign: pw.TextAlign.right)),
    ],
  );
}

import 'package:flutter_test/flutter_test.dart';
import 'package:powergym_desktop/shared/receipts/models/receipt_data.dart';
import 'package:powergym_desktop/shared/receipts/transaction_receipt_document.dart';
import 'package:powergym_desktop/features/visits/presentation/receipts/visit_receipt_document.dart';
import 'package:powergym_desktop/shared/receipts/receipt_layout_metrics.dart';

void main() {
  test('wraps using the PDF font metrics rather than character count', () {
    final short = ReceiptLayoutMetrics.wrappedLineCount('POWER GYM', 144);
    final long = ReceiptLayoutMetrics.wrappedLineCount(
      'Nama produk dengan ukuran sangat panjang untuk nota thermal',
      144,
    );

    expect(short, 1);
    expect(long, greaterThan(short));
    expect(
      ReceiptLayoutMetrics.width('WW', fontSize: 12),
      isNot(ReceiptLayoutMetrics.width('ii', fontSize: 12)),
    );
  });

  test('transaction page height grows for long metadata and many items', () async {
    final base = ReceiptData(
      kind: ReceiptKind.sales,
      receiptTitle: 'NOTA PENJUALAN PRODUK',
      transactionCode: 'SAL-2026-0001',
      transactionDate: '2026-11-24T10:00:00+07:00',
      successfulAt: null,
      paymentMethod: ReceiptPaymentMethod.cash,
      paymentStatus: ReceiptPaymentStatus.successful,
      totalAmount: '700000',
      memberName: null,
      memberCode: null,
      membershipPackage: null,
      membershipDuration: null,
      membershipDurationUnit: null,
      membershipPeriod: null,
      transactionLines: const [
        ReceiptLine(
          itemName: 'Produk pendek',
          quantity: 1,
          unitPrice: '350000',
          subtotal: '350000',
        ),
      ],
    );
    final long = ReceiptData(
      kind: ReceiptKind.sales,
      receiptTitle: 'NOTA PENJUALAN PRODUK DENGAN JUDUL YANG PANJANG',
      transactionCode: 'SAL-2026-KODE-TRANSAKSI-SANGAT-PANJANG-0001',
      transactionDate: base.transactionDate,
      successfulAt: '2026-11-24T10:01:00+07:00',
      paymentMethod: base.paymentMethod,
      paymentStatus: base.paymentStatus,
      totalAmount: '999999999999',
      memberName: 'Nama member yang sangat panjang untuk pengujian wrapping',
      memberCode: 'MEMBER-CODE-SANGAT-PANJANG-2026',
      membershipPackage: null,
      membershipDuration: null,
      membershipDurationUnit: null,
      membershipPeriod: null,
      transactionLines: List.generate(
        10,
        (index) => ReceiptLine(
          itemName:
              'Nama produk panjang nomor $index untuk pengujian layout thermal',
          quantity: index + 1,
          unitPrice: '350000',
          subtotal: '350000',
        ),
      ),
    );

    final shortDocument = await TransactionReceiptDocument.fromReceiptData(
      base,
    );
    final longDocument = await TransactionReceiptDocument.fromReceiptData(long);

    expect(shortDocument.widthMm, 58);
    expect(longDocument.widthMm, 58);
    expect(longDocument.heightPt, greaterThan(shortDocument.heightPt));
    expect(longDocument.pdfBytes, isNotEmpty);
  });

  test(
    'visit page height grows for long metadata and supports 80 mm',
    () async {
      final data = ReceiptData(
        kind: ReceiptKind.visit,
        receiptTitle: 'BUKTI PEMBAYARAN VISIT DENGAN JUDUL PANJANG',
        transactionCode: 'VISIT-CODE-SANGAT-PANJANG-2026-000001',
        transactionDate: '2026-11-24T10:00:00+07:00',
        successfulAt: '2026-11-24T10:01:00+07:00',
        paymentMethod: ReceiptPaymentMethod.cash,
        paymentStatus: ReceiptPaymentStatus.successful,
        totalAmount: '999999999999',
        memberName: null,
        memberCode: null,
        membershipPackage: null,
        membershipDuration: null,
        membershipDurationUnit: null,
        membershipPeriod: null,
        transactionLines: const [],
      );

      final document = await VisitReceiptDocument.fromReceiptData(
        data,
        paperWidthMm: 80,
      );

      expect(document.widthMm, 80);
      expect(document.heightPt, greaterThan(0));
      expect(document.pdfBytes, isNotEmpty);
    },
  );
}

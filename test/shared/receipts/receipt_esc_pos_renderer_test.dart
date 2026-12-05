import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:powergym_desktop/shared/receipts/models/receipt_data.dart';
import 'package:powergym_desktop/shared/receipts/receipt_esc_pos_renderer.dart';

ReceiptData _sales({
  String itemName = 'Produk',
  String memberName = 'Siti Zahraé',
  ReceiptPaymentStatus status = ReceiptPaymentStatus.successful,
}) => ReceiptData(
  kind: ReceiptKind.sales,
  receiptTitle: 'NOTA PENJUALAN PRODUK',
  transactionCode: 'SAL-001',
  transactionDate: '2026-11-24T10:00:00+07:00',
  successfulAt: status == ReceiptPaymentStatus.successful
      ? '2026-11-24T10:01:00+07:00'
      : null,
  paymentMethod: ReceiptPaymentMethod.cash,
  paymentStatus: status,
  totalAmount: '700000.00',
  memberName: memberName,
  memberCode: 'MEM-001',
  membershipPackage: null,
  membershipDuration: null,
  membershipDurationUnit: null,
  membershipPeriod: null,
  transactionLines: [
    ReceiptLine(
      itemName: itemName,
      quantity: 2,
      unitPrice: '350000.00',
      subtotal: '700000.00',
    ),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'starts with initialize, centers header, and feeds without cut',
    () async {
      final bytes = await ReceiptEscPosRenderer.render(_sales());

      expect(bytes.take(2), [0x1B, 0x40]);
      expect(bytes, contains(0x1B));
      expect(bytes, contains(0x0A));
      expect(
        bytes,
        isNot(containsAllInOrder([0x1D, 0x56])),
      ); // no GS V cut command
      expect(bytes.sublist(bytes.length - 3), [0x0A, 0x0A, 0x0A]);
    },
  );

  test('uses effective columns for normal and double-width modes', () {
    expect(ReceiptEscPosRenderer.effectiveColumns(EscPosFontMode.normal), 32);
    expect(
      ReceiptEscPosRenderer.effectiveColumns(EscPosFontMode.doubleWidth),
      16,
    );
    expect(
      ReceiptEscPosRenderer.effectiveColumns(
        EscPosFontMode.doubleWidthAndHeight,
      ),
      16,
    );
  });

  test('keeps quantity, unit price, subtotal, and total in payload', () async {
    final bytes = await ReceiptEscPosRenderer.render(_sales());
    final text = latin1.decode(bytes);

    expect(text, contains('2 x Rp350.000'));
    expect(text, contains('Rp700.000'));
    expect(text, contains('TOTAL'));
    expect(text, contains('BERHASIL'));
  });

  test('sanitizes non-ASCII output without changing ReceiptData', () async {
    final data = _sales(itemName: 'Produk – Premium × 3');
    final bytes = await ReceiptEscPosRenderer.render(data);
    final text = latin1.decode(bytes);

    expect(text, contains('Produk ? Premium x 3'));
    expect(text, contains('Siti Zahra?'));
    expect(data.transactionLines.single.itemName, 'Produk – Premium × 3');
    expect(data.memberName, 'Siti Zahraé');
  });

  test('wraps long item names and supports pending status', () async {
    final bytes = await ReceiptEscPosRenderer.render(
      _sales(
        itemName: 'Nama produk sangat panjang untuk thermal printer 58 mm',
        status: ReceiptPaymentStatus.pending,
      ),
    );
    final text = latin1.decode(bytes);

    expect(text, contains('Nama produk sangat panjang'));
    expect(text, contains('BELUM DIBAYAR'));
    expect(text, isNot(contains('×')));
  });

  test('renders membership metadata from ReceiptData', () async {
    final data = ReceiptData(
      kind: ReceiptKind.membershipPayment,
      receiptTitle: 'NOTA PEMBAYARAN MEMBERSHIP',
      transactionCode: 'PAY-001',
      transactionDate: '2026-11-24T10:00:00+07:00',
      successfulAt: null,
      paymentMethod: ReceiptPaymentMethod.qris,
      paymentStatus: ReceiptPaymentStatus.successful,
      totalAmount: '250000.00',
      memberName: 'Siti Zahraé',
      memberCode: 'MEM-001',
      membershipPackage: 'Paket Gym Premium',
      membershipDuration: 3,
      membershipDurationUnit: MembershipDurationUnit.month,
      membershipPeriod: const ReceiptMembershipPeriod(
        startDate: '2026-11-24',
        endDate: '2027-02-23',
      ),
      transactionLines: const [
        ReceiptLine(
          itemName: 'Paket Gym Premium',
          quantity: 1,
          unitPrice: '250000.00',
          subtotal: '250000.00',
        ),
      ],
    );

    final bytes = await ReceiptEscPosRenderer.render(data);
    final text = latin1.decode(bytes);

    expect(text, contains('Paket Gym Premium'));
    expect(text, contains('Durasi:'));
    expect(text, contains('3 bulan'));
    expect(text, contains('QRIS'));
  });
}

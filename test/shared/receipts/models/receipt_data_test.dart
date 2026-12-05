import 'package:flutter_test/flutter_test.dart';
import 'package:powergym_desktop/features/membership_transactions/data/models/membership_transaction_models.dart';
import 'package:powergym_desktop/features/sales/data/models/sales_models.dart';
import 'package:powergym_desktop/features/visits/data/models/visit_models.dart';
import 'package:powergym_desktop/shared/receipts/models/receipt_data.dart';

void main() {
  group('receiptDataFromSale', () {
    test('maps successful sale without recalculating amounts', () {
      final sale = SaleModel(
        id: 1,
        userId: 4,
        code: 'SAL-001',
        saleDate: '2026-11-24T10:00:00+07:00',
        total: '700000.00',
        method: 'tunai',
        status: 'berhasil',
        successfulAt: '2026-11-24T10:01:00+07:00',
        proofAvailable: false,
        details: [
          SaleDetailModel(
            id: 1,
            productId: 9,
            quantity: 2,
            unitPrice: '350000.00',
            subtotal: '700000.00',
          ),
        ],
      );

      final data = receiptDataFromSale(sale);

      expect(data.kind, ReceiptKind.sales);
      expect(data.paymentStatus, ReceiptPaymentStatus.successful);
      expect(data.paymentMethod, ReceiptPaymentMethod.cash);
      expect(data.transactionCode, sale.code);
      expect(data.transactionDate, sale.saleDate);
      expect(data.successfulAt, sale.successfulAt);
      expect(data.totalAmount, sale.total);
      expect(data.transactionLines.single.quantity, 2);
      expect(data.transactionLines.single.unitPrice, '350000.00');
      expect(data.transactionLines.single.subtotal, '700000.00');
    });

    test('maps pending and cancelled statuses', () {
      final base = SaleModel(
        id: 1,
        userId: 4,
        code: 'SAL-001',
        saleDate: null,
        total: '10',
        method: 'qris',
        status: 'pending',
        successfulAt: null,
        proofAvailable: false,
        details: const [],
      );

      expect(
        receiptDataFromSale(base).paymentStatus,
        ReceiptPaymentStatus.pending,
      );
      expect(
        receiptDataFromSale(
          SaleModel(
            id: base.id,
            userId: base.userId,
            code: base.code,
            saleDate: base.saleDate,
            total: base.total,
            method: base.method,
            status: 'dibatalkan',
            successfulAt: null,
            proofAvailable: base.proofAvailable,
            details: base.details,
          ),
        ).paymentStatus,
        ReceiptPaymentStatus.cancelled,
      );
    });

    test('keeps multiple lines separate', () {
      final sale = SaleModel(
        id: 1,
        userId: 4,
        code: 'SAL-002',
        saleDate: null,
        total: '30',
        method: 'tunai',
        status: 'berhasil',
        successfulAt: null,
        proofAvailable: false,
        details: [
          SaleDetailModel(
            id: 1,
            productId: 1,
            quantity: 2,
            unitPrice: '10',
            subtotal: '20',
          ),
          SaleDetailModel(
            id: 2,
            productId: 2,
            quantity: 1,
            unitPrice: '10',
            subtotal: '10',
          ),
        ],
      );

      final lines = receiptDataFromSale(sale).transactionLines;
      expect(lines, hasLength(2));
      expect(lines[0].quantity, 2);
      expect(lines[1].quantity, 1);
    });
  });

  group('receiptDataFromMembershipPayment', () {
    test('uses payment and membership snapshot values', () {
      final membership = MembershipModel(
        id: 2,
        memberId: 3,
        packageId: 4,
        packagePriceSnapshot: '250000.00',
        packageDurationSnapshot: 3,
        startDate: '2026-11-24',
        endDate: '2027-02-23',
        status: 'aktif',
      );
      final payment = MembershipPaymentModel(
        id: 5,
        membershipId: 2,
        userId: 7,
        code: 'PAY-001',
        paymentDate: '2026-11-24T10:00:00+07:00',
        amount: '250000.00',
        method: 'qris',
        status: 'berhasil',
        successfulAt: '2026-11-24T10:02:00+07:00',
        proofAvailable: true,
        membership: membership,
      );

      final data = receiptDataFromMembershipPayment(payment);

      expect(data.paymentMethod, ReceiptPaymentMethod.qris);
      expect(data.totalAmount, payment.amount);
      expect(data.successfulAt, payment.successfulAt);
      expect(data.membershipDuration, 3);
      expect(data.membershipDurationUnit, MembershipDurationUnit.month);
      expect(data.membershipPeriod?.startDate, membership.startDate);
      expect(data.membershipPeriod?.endDate, membership.endDate);
      expect(data.transactionLines.single.quantity, 1);
      expect(data.transactionLines.single.unitPrice, payment.amount);
      expect(data.transactionLines.single.subtotal, payment.amount);
    });

    test('handles missing membership relation without inventing data', () {
      final payment = MembershipPaymentModel(
        id: 5,
        membershipId: 99,
        userId: 7,
        code: 'PAY-002',
        paymentDate: null,
        amount: '100',
        method: 'cash',
        status: null,
        successfulAt: null,
        proofAvailable: false,
      );

      final data = receiptDataFromMembershipPayment(payment);

      expect(data.membershipPackage, 'Membership #99');
      expect(data.memberName, isNull);
      expect(data.membershipDuration, isNull);
      expect(data.membershipDurationUnit, isNull);
      expect(data.membershipPeriod, isNull);
      expect(data.paymentMethod, ReceiptPaymentMethod.unknown);
      expect(data.paymentStatus, ReceiptPaymentStatus.unknown);
      expect(data.successfulAt, isNull);
    });
  });

  group('receiptDataFromVisit', () {
    test('maps successful visit including operator', () {
      final visit = VisitModel(
        id: 1,
        code: 'VIS-001',
        visitedAt: '2026-11-24T10:00:00+07:00',
        fee: '15000.00',
        method: 'tunai',
        status: 'berhasil',
        paidAt: '2026-11-24T10:01:00+07:00',
        operatorName: 'Kasir',
      );

      final data = receiptDataFromVisit(visit);

      expect(data.transactionCode, visit.code);
      expect(data.transactionDate, visit.visitedAt);
      expect(data.successfulAt, visit.paidAt);
      expect(data.totalAmount, visit.fee);
      expect(data.transactionLines, isEmpty);
      expect(data.memberName, isNull);
      expect(data.memberCode, isNull);
      expect(data.operatorName, visit.operatorName);
    });

    test('maps pending visit with null successfulAt', () {
      final visit = VisitModel(
        id: 1,
        code: 'VIS-002',
        visitedAt: null,
        fee: '15000.00',
        method: 'method-lain',
        status: 'pending',
      );

      final data = receiptDataFromVisit(visit);

      expect(data.paymentStatus, ReceiptPaymentStatus.pending);
      expect(data.paymentMethod, ReceiptPaymentMethod.unknown);
      expect(data.successfulAt, isNull);
      expect(data.transactionLines, isEmpty);
    });
  });

  test('unknown status and method remain unknown', () {
    expect(
      receiptPaymentStatusFromApi('unexpected'),
      ReceiptPaymentStatus.unknown,
    );
    expect(
      receiptPaymentMethodFromApi('unexpected'),
      ReceiptPaymentMethod.unknown,
    );
  });
}

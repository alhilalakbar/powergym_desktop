import 'package:powergym_desktop/features/membership_transactions/data/models/membership_transaction_models.dart';
import 'package:powergym_desktop/features/sales/data/models/sales_models.dart';
import 'package:powergym_desktop/features/visits/data/models/visit_models.dart';

enum ReceiptKind { sales, membershipPayment, visit }

enum ReceiptPaymentStatus { pending, successful, cancelled, unknown }

enum ReceiptPaymentMethod { cash, qris, unknown }

/// The backend applies membership snapshot duration with addMonthsNoOverflow.
enum MembershipDurationUnit { month }

class ReceiptMembershipPeriod {
  const ReceiptMembershipPeriod({this.startDate, this.endDate});

  final String? startDate;
  final String? endDate;
}

class ReceiptLine {
  const ReceiptLine({
    required this.itemName,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });

  final String itemName;
  final int quantity;
  final String unitPrice;
  final String subtotal;
}

class ReceiptData {
  const ReceiptData({
    required this.kind,
    required this.receiptTitle,
    required this.transactionCode,
    required this.transactionDate,
    required this.successfulAt,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.totalAmount,
    required this.memberName,
    required this.memberCode,
    this.operatorName,
    required this.membershipPackage,
    required this.membershipDuration,
    required this.membershipDurationUnit,
    required this.membershipPeriod,
    required this.transactionLines,
  });

  final ReceiptKind kind;
  final String receiptTitle;
  final String transactionCode;
  final String? transactionDate;
  final String? successfulAt;
  final ReceiptPaymentMethod paymentMethod;
  final ReceiptPaymentStatus paymentStatus;
  final String totalAmount;
  final String? memberName;
  final String? memberCode;
  final String? operatorName;
  final String? membershipPackage;
  final int? membershipDuration;
  final MembershipDurationUnit? membershipDurationUnit;
  final ReceiptMembershipPeriod? membershipPeriod;
  final List<ReceiptLine> transactionLines;
}

ReceiptData receiptDataFromSale(SaleModel sale) => ReceiptData(
  kind: ReceiptKind.sales,
  receiptTitle: 'NOTA PENJUALAN PRODUK',
  transactionCode: sale.code,
  transactionDate: sale.saleDate,
  successfulAt: sale.successfulAt,
  paymentMethod: receiptPaymentMethodFromApi(sale.method),
  paymentStatus: receiptPaymentStatusFromApi(sale.status),
  totalAmount: sale.total,
  memberName: null,
  memberCode: null,
  operatorName: null,
  membershipPackage: null,
  membershipDuration: null,
  membershipDurationUnit: null,
  membershipPeriod: null,
  transactionLines: sale.details
      .map(
        (detail) => ReceiptLine(
          itemName: detail.product?.name ?? 'Produk #${detail.productId}',
          quantity: detail.quantity,
          unitPrice: detail.unitPrice,
          subtotal: detail.subtotal,
        ),
      )
      .toList(growable: false),
);

ReceiptData receiptDataFromMembershipPayment(MembershipPaymentModel payment) {
  final membership = payment.membership;
  final packageName =
      membership?.package?.name ?? 'Membership #${payment.membershipId}';
  final duration = membership?.packageDurationSnapshot;

  return ReceiptData(
    kind: ReceiptKind.membershipPayment,
    receiptTitle: 'NOTA PEMBAYARAN MEMBERSHIP',
    transactionCode: payment.code,
    transactionDate: payment.paymentDate,
    successfulAt: payment.successfulAt,
    paymentMethod: receiptPaymentMethodFromApi(payment.method),
    paymentStatus: receiptPaymentStatusFromApi(payment.status),
    totalAmount: payment.amount,
    memberName: membership?.member?.name,
    memberCode: membership?.member?.code,
    operatorName: null,
    membershipPackage: packageName,
    membershipDuration: duration,
    // MembershipPaymentService confirms the snapshot using addMonthsNoOverflow.
    membershipDurationUnit: duration == null
        ? null
        : MembershipDurationUnit.month,
    membershipPeriod: membership == null
        ? null
        : ReceiptMembershipPeriod(
            startDate: membership.startDate,
            endDate: membership.endDate,
          ),
    transactionLines: [
      ReceiptLine(
        itemName: packageName,
        quantity: 1,
        unitPrice: payment.amount,
        subtotal: payment.amount,
      ),
    ],
  );
}

ReceiptData receiptDataFromVisit(VisitModel visit) => ReceiptData(
  kind: ReceiptKind.visit,
  receiptTitle: 'BUKTI PEMBAYARAN VISIT',
  transactionCode: visit.code,
  transactionDate: visit.visitedAt,
  successfulAt: visit.paidAt,
  paymentMethod: receiptPaymentMethodFromApi(visit.method),
  paymentStatus: receiptPaymentStatusFromApi(visit.status),
  totalAmount: visit.fee,
  memberName: null,
  memberCode: null,
  operatorName: visit.operatorName,
  membershipPackage: null,
  membershipDuration: null,
  membershipDurationUnit: null,
  membershipPeriod: null,
  transactionLines: const [],
);

ReceiptPaymentStatus receiptPaymentStatusFromApi(String? value) =>
    switch (value) {
      'pending' => ReceiptPaymentStatus.pending,
      'berhasil' => ReceiptPaymentStatus.successful,
      'dibatalkan' => ReceiptPaymentStatus.cancelled,
      _ => ReceiptPaymentStatus.unknown,
    };

ReceiptPaymentMethod receiptPaymentMethodFromApi(String? value) =>
    switch (value) {
      'tunai' => ReceiptPaymentMethod.cash,
      'qris' => ReceiptPaymentMethod.qris,
      _ => ReceiptPaymentMethod.unknown,
    };

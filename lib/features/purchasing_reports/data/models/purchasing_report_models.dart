import 'package:powergym_desktop/features/purchasing/stock_purchases/data/models/stock_purchase_models.dart';

class PurchasingReportModel {
  const PurchasingReportModel({
    required this.id,
    required this.code,
    required this.purchaseDate,
    required this.supplier,
    required this.request,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.total,
    required this.receiptStatus,
    required this.purchaseStatus,
    required this.details,
    this.paymentProofAvailable = false,
    this.supplierNoteAvailable = false,
    this.receipts = const [],
  });
  final int id;
  final String code,
      purchaseDate,
      paymentMethod,
      paymentStatus,
      total,
      receiptStatus,
      purchaseStatus;
  final SupplierSummaryModel? supplier;
  final PurchaseRequestSummaryModel? request;
  final List<StockPurchaseDetailModel> details;
  final bool paymentProofAvailable, supplierNoteAvailable;
  final List<ReceiptModel> receipts;

  factory PurchasingReportModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>() ?? const {};
    return PurchasingReportModel(
      id: (map['id_pembelian_stok'] as num?)?.toInt() ?? 0,
      code: '${map['kode_pembelian'] ?? ''}',
      purchaseDate: '${map['tanggal_pembelian'] ?? ''}',
      supplier: map['supplier'] == null
          ? null
          : SupplierSummaryModel.fromJson(map['supplier']),
      request: map['request'] == null
          ? null
          : PurchaseRequestSummaryModel.fromJson(map['request']),
      paymentMethod: '${map['metode_pembayaran'] ?? ''}',
      paymentStatus: '${map['status_pembayaran'] ?? ''}',
      total: '${map['total_harga'] ?? ''}',
      receiptStatus: '${map['status_penerimaan'] ?? ''}',
      purchaseStatus: '${map['status_pembelian'] ?? ''}',
      paymentProofAvailable: map['bukti_pembayaran'] == true,
      supplierNoteAvailable: map['bukti_nota'] == true,
      details: ((map['details'] as List?) ?? const [])
          .map(StockPurchaseDetailModel.fromJson)
          .toList(),
      receipts: ((map['receipts'] as List?) ?? const [])
          .map(ReceiptModel.fromJson)
          .toList(),
    );
  }
}

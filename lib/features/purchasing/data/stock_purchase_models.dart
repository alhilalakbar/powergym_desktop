class PurchaseRequestSummaryModel {
  const PurchaseRequestSummaryModel({
    required this.id,
    required this.code,
    required this.status,
  });
  final int id;
  final String code;
  final String status;

  factory PurchaseRequestSummaryModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>() ?? const {};
    return PurchaseRequestSummaryModel(
      id: (map['id_permintaan'] as num?)?.toInt() ?? 0,
      code: '${map['kode_permintaan'] ?? ''}',
      status: '${map['status_permintaan'] ?? ''}',
    );
  }
}

class SupplierSummaryModel {
  const SupplierSummaryModel({
    required this.id,
    required this.code,
    required this.name,
    this.status,
  });
  final int id;
  final String code;
  final String name;
  final String? status;

  factory SupplierSummaryModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>() ?? const {};
    return SupplierSummaryModel(
      id: (map['id_supplier_produk'] as num?)?.toInt() ?? 0,
      code: '${map['kode_supplier_produk'] ?? ''}',
      name: '${map['nama_supplier'] ?? ''}',
      status: map['status_supplier'] as String?,
    );
  }
}

class ProductSummaryModel {
  const ProductSummaryModel({
    required this.id,
    required this.code,
    required this.name,
  });

  final int id;
  final String code;
  final String name;

  factory ProductSummaryModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>() ?? const {};
    return ProductSummaryModel(
      id: (map['id_produk'] as num?)?.toInt() ?? 0,
      code: '${map['kode_produk'] ?? ''}',
      name: '${map['nama_produk'] ?? ''}',
    );
  }
}

class StockPurchaseDetailModel {
  const StockPurchaseDetailModel({
    required this.id,
    required this.productId,
    required this.product,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
    required this.receivedQuantity,
    required this.remainingQuantity,
    this.receipts = const [],
  });
  final int id, productId, quantity, receivedQuantity, remainingQuantity;
  final ProductSummaryModel? product;
  final String unitPrice, subtotal;
  final List<ReceiptDetailModel> receipts;

  factory StockPurchaseDetailModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>() ?? const {};
    return StockPurchaseDetailModel(
      id: (map['id_detail_pembelian_stok'] as num?)?.toInt() ?? 0,
      productId: (map['id_produk'] as num?)?.toInt() ?? 0,
      product: map['produk'] == null
          ? null
          : ProductSummaryModel.fromJson(map['produk']),
      quantity: (map['jumlah'] as num?)?.toInt() ?? 0,
      unitPrice: '${map['harga_beli_satuan'] ?? ''}',
      subtotal: '${map['subtotal'] ?? ''}',
      receivedQuantity: (map['jumlah_diterima'] as num?)?.toInt() ?? 0,
      remainingQuantity: (map['qty_tersisa'] as num?)?.toInt() ?? 0,
      receipts: ((map['receipts'] as List?) ?? const [])
          .map(ReceiptDetailModel.fromJson)
          .toList(),
    );
  }
}

class StockPurchaseModel {
  const StockPurchaseModel({
    required this.id,
    required this.requestId,
    required this.request,
    required this.supplierId,
    required this.supplier,
    required this.userId,
    required this.code,
    required this.purchaseDate,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.total,
    required this.receiptStatus,
    required this.purchaseStatus,
    required this.cancelledAt,
    required this.cancelledById,
    required this.cancelReason,
    required this.details,
    required this.receipts,
    required this.paymentProofAvailable,
    required this.supplierNoteAvailable,
  });
  final int id, requestId, supplierId, userId;
  final PurchaseRequestSummaryModel? request;
  final SupplierSummaryModel? supplier;
  final String code, purchaseDate, paymentMethod, paymentStatus, total;
  final String receiptStatus, purchaseStatus;
  final String? cancelledAt, cancelReason;
  final bool paymentProofAvailable, supplierNoteAvailable;
  final int? cancelledById;
  final List<StockPurchaseDetailModel> details;
  final List<ReceiptModel> receipts;

  factory StockPurchaseModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>() ?? const {};
    return StockPurchaseModel(
      id: (map['id_pembelian_stok'] as num?)?.toInt() ?? 0,
      requestId: (map['id_permintaan'] as num?)?.toInt() ?? 0,
      request: map['request'] == null
          ? null
          : PurchaseRequestSummaryModel.fromJson(map['request']),
      supplierId: (map['id_supplier_produk'] as num?)?.toInt() ?? 0,
      supplier: map['supplier'] == null
          ? null
          : SupplierSummaryModel.fromJson(map['supplier']),
      userId: (map['id_pengguna'] as num?)?.toInt() ?? 0,
      code: '${map['kode_pembelian'] ?? ''}',
      purchaseDate: '${map['tanggal_pembelian'] ?? ''}',
      paymentMethod: '${map['metode_pembayaran'] ?? ''}',
      paymentStatus: '${map['status_pembayaran'] ?? ''}',
      total: '${map['total_harga'] ?? ''}',
      receiptStatus: '${map['status_penerimaan'] ?? ''}',
      purchaseStatus: '${map['status_pembelian'] ?? ''}',
      cancelledAt: map['tanggal_pembatalan']?.toString(),
      cancelledById: (map['id_pembatal'] as num?)?.toInt(),
      cancelReason: map['alasan_pembatalan'] as String?,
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

class ReceiptDetailModel {
  const ReceiptDetailModel({
    required this.id,
    required this.purchaseDetailId,
    required this.productId,
    required this.productCode,
    required this.productName,
    required this.quantity,
    required this.remainingQuantity,
  });
  final int id, purchaseDetailId, productId, quantity, remainingQuantity;
  final String? productCode, productName;
  factory ReceiptDetailModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>() ?? const {};
    return ReceiptDetailModel(
      id: (map['id_detail_penerimaan'] as num?)?.toInt() ?? 0,
      purchaseDetailId: (map['id_detail_pembelian_stok'] as num?)?.toInt() ?? 0,
      productId: ((map['produk'] as Map?)?['id_produk'] as num?)?.toInt() ?? 0,
      productCode: ((map['produk'] as Map?)?['kode_produk'])?.toString(),
      productName: ((map['produk'] as Map?)?['nama_produk'])?.toString(),
      quantity: (map['jumlah'] as num?)?.toInt() ?? 0,
      remainingQuantity: (map['qty_tersisa'] as num?)?.toInt() ?? 0,
    );
  }
}

class ReceiptModel {
  const ReceiptModel({
    required this.id,
    required this.code,
    required this.receiverId,
    required this.purchaseId,
    required this.purchaseCode,
    required this.supplierName,
    required this.date,
    required this.note,
    required this.details,
  });
  final int id, receiverId, purchaseId;
  final String code, date;
  final String? purchaseCode, supplierName;
  final String? note;
  final List<ReceiptDetailModel> details;
  factory ReceiptModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>() ?? const {};
    return ReceiptModel(
      id: (map['id_penerimaan'] as num?)?.toInt() ?? 0,
      code: '${map['kode_penerimaan'] ?? ''}',
      receiverId: (map['id_penerima'] as num?)?.toInt() ?? 0,
      purchaseId:
          ((map['id_pembelian_stok'] ??
                      (map['purchase'] as Map?)?['id_pembelian_stok'])
                  as num?)
              ?.toInt() ??
          0,
      purchaseCode: ((map['purchase'] as Map?)?['kode_pembelian'])?.toString(),
      supplierName:
          (((map['purchase'] as Map?)?['supplier'] as Map?)?['nama_supplier'])
              ?.toString(),
      date: '${map['tanggal_penerimaan'] ?? ''}',
      note: map['catatan'] as String?,
      details: ((map['details'] as List?) ?? const [])
          .map(ReceiptDetailModel.fromJson)
          .toList(),
    );
  }
}

class StockPurchaseDetailInput {
  const StockPurchaseDetailInput({
    required this.productId,
    required this.quantity,
    required this.unitPrice,
  });
  final int productId, quantity;
  final String unitPrice;
  Map<String, dynamic> toJson() => {
    'id_produk': productId,
    'jumlah': quantity,
    'harga_beli_satuan': unitPrice,
  };
}

class ReceiptDetailInput {
  const ReceiptDetailInput({
    required this.purchaseDetailId,
    required this.quantity,
  });
  final int purchaseDetailId, quantity;
  Map<String, dynamic> toJson() => {
    'id_detail_pembelian_stok': purchaseDetailId,
    'jumlah': quantity,
  };
}

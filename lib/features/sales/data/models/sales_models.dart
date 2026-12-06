import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';

class SaleDetailModel {
  const SaleDetailModel({
    required this.id,
    required this.productId,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
    this.hpp,
    this.hppComplete = false,
    this.hppStatus,
    this.product,
  });

  final int id, productId, quantity;
  final String unitPrice, subtotal;
  final String? hpp;
  final bool hppComplete;
  final String? hppStatus;
  final ProductModel? product;

  factory SaleDetailModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>() ?? const {};
    return SaleDetailModel(
      id: (map['id_detail_penjualan'] as num?)?.toInt() ?? 0,
      productId: (map['id_produk'] as num?)?.toInt() ?? 0,
      quantity: (map['jumlah'] as num?)?.toInt() ?? 0,
      unitPrice: '${map['harga_jual_satuan'] ?? ''}',
      subtotal: '${map['subtotal'] ?? ''}',
      hpp: map['hpp_satuan']?.toString(),
      hppComplete: map['hpp_complete'] as bool? ?? map['hpp_satuan'] != null,
      hppStatus: map['hpp_status']?.toString(),
      product: map['produk'] == null
          ? null
          : ProductModel.fromJson(map['produk']),
    );
  }
}

class SaleModel {
  const SaleModel({
    required this.id,
    required this.userId,
    required this.code,
    required this.saleDate,
    required this.total,
    required this.method,
    required this.status,
    required this.successfulAt,
    required this.proofAvailable,
    required this.details,
    this.user,
  });

  final int id, userId;
  final String code, total, method, status;
  final String? saleDate, successfulAt;
  final bool proofAvailable;
  final List<SaleDetailModel> details;
  final Map<String, dynamic>? user;

  factory SaleModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>() ?? const {};
    return SaleModel(
      id: (map['id_penjualan'] as num?)?.toInt() ?? 0,
      userId: (map['id_pengguna'] as num?)?.toInt() ?? 0,
      code: '${map['kode_penjualan'] ?? ''}',
      saleDate: map['tanggal_penjualan']?.toString(),
      total: '${map['total_harga'] ?? ''}',
      method: '${map['metode_pembayaran'] ?? ''}',
      status: '${map['status_pembayaran'] ?? ''}',
      successfulAt: map['waktu_pembayaran_berhasil']?.toString(),
      proofAvailable: map['bukti_pembayaran'] == true,
      user: (map['pengguna'] as Map?)?.cast<String, dynamic>(),
      details: ((map['details'] as List?) ?? const [])
          .map(SaleDetailModel.fromJson)
          .toList(growable: false),
    );
  }
}

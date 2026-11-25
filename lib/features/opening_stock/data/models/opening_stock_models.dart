import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';

class OpeningStockDetailModel {
  const OpeningStockDetailModel({
    required this.product,
    required this.productId,
    required this.quantity,
    required this.cost,
    required this.subtotal,
    required this.remaining,
  });
  final ProductModel? product;
  final int productId;
  final int quantity;
  final String cost;
  final String subtotal;
  final int remaining;

  factory OpeningStockDetailModel.fromJson(Object? value) {
    final map = (value as Map).cast<String, dynamic>();
    final product = map['produk'] == null
        ? null
        : ProductModel.fromJson(map['produk']);
    return OpeningStockDetailModel(
      product: product,
      productId: (map['id_produk'] as num).toInt(),
      quantity: (map['jumlah'] as num).toInt(),
      cost: '${map['harga_perolehan_satuan']}',
      subtotal: '${map['subtotal']}',
      remaining: (map['qty_tersisa'] as num?)?.toInt() ?? 0,
    );
  }
}

class OpeningStockModel {
  const OpeningStockModel({
    required this.id,
    required this.code,
    required this.status,
    required this.date,
    required this.note,
    required this.total,
    required this.details,
    this.userName,
  });
  final int id;
  final String code, status, date, note, total;
  final String? userName;
  final List<OpeningStockDetailModel> details;

  factory OpeningStockModel.fromJson(Object? value) {
    final map = (value as Map).cast<String, dynamic>();
    return OpeningStockModel(
      id: (map['id_stok_awal'] as num).toInt(),
      code: map['kode_stok_awal'] as String,
      status: (map['status_stok_awal'] as String?) ?? 'draft',
      date: '${map['tanggal_pencatatan']}',
      note: (map['catatan'] as String?) ?? '',
      total: '${map['total_nilai'] ?? 0}',
      userName: (map['pengguna'] as Map?)?['nama_lengkap'] as String?,
      details: ((map['details'] as List?) ?? const [])
          .map(OpeningStockDetailModel.fromJson)
          .toList(),
    );
  }
}

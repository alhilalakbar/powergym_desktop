class ProductModel {
  const ProductModel({
    required this.id,
    required this.categoryId,
    this.categoryName,
    required this.code,
    required this.name,
    required this.price,
    required this.stock,
    required this.minimumStock,
    required this.maximumStock,
    this.reservedStock = 0,
    this.purchaseCapacity = 0,
    this.capacityAvailable = true,
    required this.status,
  });
  final int id,
      categoryId,
      stock,
      minimumStock,
      maximumStock,
      reservedStock,
      purchaseCapacity;
  final bool capacityAvailable;
  final String code, name, price, status;
  final String? categoryName;
  factory ProductModel.fromJson(Object? value) {
    final m = (value as Map).cast<String, dynamic>();
    return ProductModel(
      id: (m['id_produk'] as num).toInt(),
      categoryId: (m['id_kategori_produk'] as num).toInt(),
      categoryName: (m['kategori'] as Map?)?['nama_kategori'] as String?,
      code: m['kode_produk'] as String,
      name: m['nama_produk'] as String,
      price: '${m['harga']}',
      stock: (m['stok'] as num).toInt(),
      minimumStock: (m['stok_minimum'] as num).toInt(),
      maximumStock: (m['stok_maksimum'] as num?)?.toInt() ?? 0,
      reservedStock:
          _capacityNumber(m['stok_dipesan'] ?? m['reserved_stock'])?.toInt() ??
          0,
      purchaseCapacity: _capacityNumber(m['kapasitas_pembelian'])?.toInt() ?? 0,
      capacityAvailable:
          _capacityNumber(m['stok_dipesan'] ?? m['reserved_stock']) != null &&
          _capacityNumber(m['kapasitas_pembelian']) != null,
      status: m['status_produk'] as String,
    );
  }

  static num? _capacityNumber(Object? value) {
    if (value is num && value.isFinite) return value;
    if (value is String) {
      final parsed = num.tryParse(value.trim());
      return parsed != null && parsed.isFinite ? parsed : null;
    }
    return null;
  }
}

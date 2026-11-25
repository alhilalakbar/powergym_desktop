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
    required this.status,
  });
  final int id, categoryId, stock, minimumStock;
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
      status: m['status_produk'] as String,
    );
  }
}

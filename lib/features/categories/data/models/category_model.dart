class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    this.status = 'aktif',
  });
  final int id;
  final String name, status;
  factory CategoryModel.fromJson(Object? value) {
    final m = (value as Map).cast<String, dynamic>();
    return CategoryModel(
      id: (m['id_kategori_produk'] as num).toInt(),
      name: m['nama_kategori'] as String,
      status: (m['status_kategori'] as String?) ?? 'aktif',
    );
  }
}

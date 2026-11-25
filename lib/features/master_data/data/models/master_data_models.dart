export '../../../../shared/models/pagination.dart';
export '../../../members/data/models/member_model.dart';
export '../../../packages/data/models/membership_package_model.dart';
export '../../../categories/data/models/category_model.dart';
export '../../../products/data/models/product_model.dart';
export '../../../suppliers/data/models/supplier_model.dart';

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

class SupplierModel {
  const SupplierModel({
    required this.id,
    required this.code,
    required this.name,
    required this.phone,
    required this.address,
    required this.status,
  });
  final int id;
  final String code, name, status;
  final String? phone, address;
  factory SupplierModel.fromJson(Object? value) {
    final m = (value as Map).cast<String, dynamic>();
    return SupplierModel(
      id: (m['id_supplier_produk'] as num).toInt(),
      code: m['kode_supplier_produk'] as String,
      name: m['nama_supplier'] as String,
      phone: m['nomor_telepon'] as String?,
      address: m['alamat_supplier'] as String?,
      status: m['status_supplier'] as String,
    );
  }
}

String formatRupiah(String value) {
  final amount = double.tryParse(value.replaceAll(',', '')) ?? 0;
  final whole = amount.round().toString();
  final grouped = whole.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return 'Rp$grouped';
}

String formatDisplayDate(String value) {
  final parts = value.split('-');
  return parts.length == 3 ? '${parts[2]}-${parts[1]}-${parts[0]}' : value;
}

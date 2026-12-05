export '../../../shared/models/pagination.dart';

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
    final reservedRaw = m['stok_dipesan'] ?? m['reserved_stock'];
    final capacityRaw = m['kapasitas_pembelian'];
    final reserved = _capacityNumber(reservedRaw);
    final capacity = _capacityNumber(capacityRaw);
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
      reservedStock: reserved?.toInt() ?? 0,
      purchaseCapacity: capacity?.toInt() ?? 0,
      capacityAvailable: reserved != null && capacity != null,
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

class MembershipPackageModel {
  const MembershipPackageModel({
    required this.id,
    required this.code,
    required this.name,
    required this.duration,
    required this.price,
    required this.status,
  });
  final int id, duration;
  final String code, name, price, status;
  factory MembershipPackageModel.fromJson(Object? value) {
    final map = (value as Map).cast<String, dynamic>();
    return MembershipPackageModel(
      id: (map['id_paket_membership'] as num).toInt(),
      code: map['kode_paket_membership'] as String,
      name: map['nama_paket_membership'] as String,
      duration: (map['durasi'] as num).toInt(),
      price: '${map['harga']}',
      status: map['status_paket'] as String,
    );
  }
}

class MemberModel {
  const MemberModel({
    required this.id,
    required this.code,
    required this.name,
    required this.registrationDate,
    required this.status,
  });
  final int id;
  final String code, name, registrationDate, status;
  factory MemberModel.fromJson(Object? value) {
    final map = (value as Map).cast<String, dynamic>();
    return MemberModel(
      id: (map['id_member'] as num).toInt(),
      code: map['kode_member'] as String,
      name: map['nama_member'] as String,
      registrationDate: map['tanggal_daftar'] as String,
      status: map['status_member'] as String,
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

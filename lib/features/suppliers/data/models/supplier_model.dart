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

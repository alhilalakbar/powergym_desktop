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

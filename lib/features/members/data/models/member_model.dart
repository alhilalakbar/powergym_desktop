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

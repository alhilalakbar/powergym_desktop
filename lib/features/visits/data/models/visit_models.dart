import 'package:powergym_desktop/shared/models/pagination.dart';

class VisitModel {
  const VisitModel({
    required this.id,
    required this.code,
    required this.visitedAt,
    required this.fee,
    required this.method,
    required this.status,
    this.paidAt,
    this.operatorName,
    this.proofAvailable = false,
  });
  final int id;
  final String code, fee, method, status;
  final String? visitedAt, paidAt, operatorName;
  final bool proofAvailable;
  factory VisitModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>();
    if (map == null) throw const FormatException('Data visit tidak valid.');
    final user = (map['pengguna'] as Map?)?.cast<String, dynamic>();
    return VisitModel(
      id: (map['id_visit'] as num?)?.toInt() ?? 0,
      code: '${map['kode_visit'] ?? ''}',
      visitedAt: map['tanggal_kunjungan']?.toString(),
      fee: '${map['biaya_masuk'] ?? ''}',
      method: '${map['metode_pembayaran'] ?? ''}',
      status: '${map['status_pembayaran'] ?? ''}',
      paidAt: map['waktu_pembayaran_berhasil']?.toString(),
      operatorName: user?['nama_lengkap']?.toString(),
      proofAvailable: map['bukti_pembayaran'] == true,
    );
  }
}

class VisitListResult {
  const VisitListResult(this.items, this.meta);
  final List<VisitModel> items;
  final PaginationMeta meta;
}

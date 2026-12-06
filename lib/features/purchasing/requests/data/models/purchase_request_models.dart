import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';

class PurchaseRequestDetailModel {
  const PurchaseRequestDetailModel({
    required this.id,
    required this.productId,
    required this.product,
    required this.requested,
    required this.approved,
    this.ordered = 0,
    this.remaining = 0,
    this.note = '',
  });
  final int id, productId, requested;
  final ProductModel? product;
  final int? approved;
  final int ordered, remaining;
  final String note;
  factory PurchaseRequestDetailModel.fromJson(Object? value) {
    final m = (value as Map).cast<String, dynamic>();
    return PurchaseRequestDetailModel(
      id: (m['id_detail_permintaan'] as num).toInt(),
      productId: (m['id_produk'] as num).toInt(),
      product: m['produk'] == null ? null : ProductModel.fromJson(m['produk']),
      requested: (m['jumlah_diminta'] as num).toInt(),
      approved: (m['jumlah_disetujui'] as num?)?.toInt(),
      ordered: (m['jumlah_sudah_dipesan'] as num?)?.toInt() ?? 0,
      remaining: (m['jumlah_tersisa'] as num?)?.toInt() ?? 0,
      note: (m['catatan'] as String?) ?? '',
    );
  }
}

class PurchaseRequestModel {
  const PurchaseRequestModel({
    required this.id,
    required this.code,
    required this.status,
    required this.date,
    required this.reason,
    required this.note,
    required this.details,
    this.approvedAt,
    this.applicant,
    this.approver,
    this.approvalNote = '',
  });
  final int id;
  final String code, status, date, reason, note;
  final String approvalNote;
  final String? approvedAt, applicant, approver;
  final List<PurchaseRequestDetailModel> details;
  factory PurchaseRequestModel.fromJson(Object? value) {
    final m = (value as Map).cast<String, dynamic>();
    String? person(Object? v) => (v as Map?)?['nama_lengkap'] as String?;
    return PurchaseRequestModel(
      id: (m['id_permintaan'] as num).toInt(),
      code: m['kode_permintaan'] as String,
      status: m['status_permintaan'] as String,
      date: '${m['tanggal_permintaan']}',
      reason: (m['alasan'] as String?) ?? '',
      note: (m['catatan'] as String?) ?? '',
      approvalNote: (m['catatan_persetujuan'] as String?) ?? '',
      approvedAt: m['tanggal_persetujuan'] == null
          ? null
          : '${m['tanggal_persetujuan']}',
      applicant: person(m['pengaju']),
      approver: person(m['penyetuju']),
      details: ((m['details'] as List?) ?? const [])
          .map(PurchaseRequestDetailModel.fromJson)
          .toList(),
    );
  }
}

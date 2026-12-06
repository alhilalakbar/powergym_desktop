import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';

class RfidMemberResolution {
  const RfidMemberResolution({
    required this.memberId,
    required this.memberCode,
    required this.memberName,
    required this.registrationDate,
    required this.memberStatus,
    required this.cardId,
    required this.uid,
    required this.cardStatus,
  });

  final int memberId;
  final String memberCode;
  final String memberName;
  final String registrationDate;
  final String memberStatus;
  final int cardId;
  final String uid;
  final String cardStatus;

  factory RfidMemberResolution.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>() ?? const {};
    return RfidMemberResolution(
      memberId: (map['id_member'] as num?)?.toInt() ?? 0,
      memberCode: '${map['kode_member'] ?? ''}',
      memberName: '${map['nama_member'] ?? ''}',
      registrationDate: '${map['tanggal_daftar'] ?? ''}',
      memberStatus: '${map['status_member'] ?? ''}',
      cardId: (map['id_rfid_cards'] as num?)?.toInt() ?? 0,
      uid: '${map['uuid_kartu'] ?? ''}',
      cardStatus: '${map['status_kartu'] ?? ''}',
    );
  }
}

class MembershipModel {
  const MembershipModel({
    required this.id,
    required this.memberId,
    required this.packageId,
    required this.packagePriceSnapshot,
    required this.packageDurationSnapshot,
    required this.startDate,
    required this.endDate,
    required this.status,
    this.member,
    this.package,
    this.payment,
  });

  final int id, memberId, packageId;
  final String packagePriceSnapshot;
  final int? packageDurationSnapshot;
  final String? startDate, endDate, status;
  final MemberModel? member;
  final MembershipPackageModel? package;
  final MembershipPaymentModel? payment;

  factory MembershipModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>() ?? const {};
    return MembershipModel(
      id: (map['id_membership'] as num?)?.toInt() ?? 0,
      memberId: (map['id_member'] as num?)?.toInt() ?? 0,
      packageId: (map['id_paket_membership'] as num?)?.toInt() ?? 0,
      packagePriceSnapshot: '${map['harga_paket_snapshot'] ?? ''}',
      packageDurationSnapshot: (map['durasi_paket_snapshot'] as num?)?.toInt(),
      startDate: map['tanggal_mulai']?.toString(),
      endDate: map['tanggal_berakhir']?.toString(),
      status: map['status_membership']?.toString(),
      member: map['member'] == null
          ? null
          : MemberModel.fromJson(map['member']),
      package: map['paket'] == null
          ? null
          : MembershipPackageModel.fromJson(map['paket']),
      payment: map['pembayaran'] == null
          ? null
          : MembershipPaymentModel.fromJson(map['pembayaran']),
    );
  }
}

class MembershipPaymentModel {
  const MembershipPaymentModel({
    required this.id,
    required this.membershipId,
    required this.userId,
    required this.code,
    required this.paymentDate,
    required this.amount,
    required this.method,
    required this.status,
    required this.successfulAt,
    required this.proofAvailable,
    this.membership,
  });

  final int id, membershipId, userId;
  final String code, amount, method;
  final String? paymentDate, status, successfulAt;
  final bool proofAvailable;
  final MembershipModel? membership;

  factory MembershipPaymentModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>() ?? const {};
    return MembershipPaymentModel(
      id: (map['id_pembayaran_membership'] as num?)?.toInt() ?? 0,
      membershipId: (map['id_membership'] as num?)?.toInt() ?? 0,
      userId: (map['id_pengguna'] as num?)?.toInt() ?? 0,
      code: '${map['kode_pembayaran_membership'] ?? ''}',
      paymentDate: map['tanggal_pembayaran']?.toString(),
      amount: '${map['jumlah_pembayaran'] ?? ''}',
      method: '${map['metode_pembayaran'] ?? ''}',
      status: map['status_pembayaran']?.toString(),
      successfulAt: map['waktu_pembayaran_berhasil']?.toString(),
      proofAvailable: map['bukti_pembayaran'] == true,
      membership: map['membership'] == null
          ? null
          : MembershipModel.fromJson(map['membership']),
    );
  }
}

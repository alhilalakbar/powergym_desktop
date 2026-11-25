class MemberStatusModel {
  const MemberStatusModel({
    required this.memberId,
    required this.code,
    required this.name,
    required this.memberStatus,
    required this.membership,
    this.lastMembership,
    required this.rfid,
  });

  final int memberId;
  final String code;
  final String name;
  final String memberStatus;
  final MemberStatusMembership? membership;
  final MemberStatusLastMembership? lastMembership;
  final MemberStatusRfid rfid;

  factory MemberStatusModel.fromJson(Object? value) {
    final map = (value as Map).cast<String, dynamic>();
    return MemberStatusModel(
      memberId: (map['id_member'] as num).toInt(),
      code: '${map['kode_member'] ?? '—'}',
      name: '${map['nama_member'] ?? '—'}',
      memberStatus: '${map['status_member'] ?? ''}',
      membership: map['membership'] == null
          ? null
          : MemberStatusMembership.fromJson(map['membership']),
      lastMembership: map['last_membership'] == null
          ? null
          : MemberStatusLastMembership.fromJson(map['last_membership']),
      rfid: MemberStatusRfid.fromJson(map['rfid']),
    );
  }
}

class MemberStatusLastMembership {
  const MemberStatusLastMembership({
    required this.id,
    required this.packageName,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.paymentStatus,
  });

  final int id;
  final String? packageName;
  final String? startDate;
  final String? endDate;
  final String status;
  final String? paymentStatus;

  factory MemberStatusLastMembership.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>() ?? const {};
    return MemberStatusLastMembership(
      id: (map['id_membership'] as num?)?.toInt() ?? 0,
      packageName: map['nama_paket']?.toString(),
      startDate: map['tanggal_mulai']?.toString(),
      endDate: map['tanggal_berakhir']?.toString(),
      status: '${map['status_membership'] ?? ''}',
      paymentStatus: map['status_pembayaran']?.toString(),
    );
  }
}

class MemberStatusMembership {
  const MemberStatusMembership({
    required this.packageName,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.remainingDays,
  });

  final String? packageName;
  final String? startDate;
  final String? endDate;
  final String status;
  final int? remainingDays;

  factory MemberStatusMembership.fromJson(Object? value) {
    final map = (value as Map).cast<String, dynamic>();
    return MemberStatusMembership(
      packageName: map['nama_paket']?.toString(),
      startDate: map['tanggal_mulai']?.toString(),
      endDate: map['tanggal_berakhir']?.toString(),
      status: '${map['status_membership'] ?? ''}',
      remainingDays: (map['sisa_hari'] as num?)?.toInt(),
    );
  }
}

class MemberStatusRfid {
  const MemberStatusRfid({required this.registered, required this.status});
  final bool registered;
  final String? status;

  factory MemberStatusRfid.fromJson(Object? value) {
    final map = (value as Map).cast<String, dynamic>();
    return MemberStatusRfid(
      registered: map['terdaftar'] == true,
      status: map['status_kartu']?.toString(),
    );
  }
}

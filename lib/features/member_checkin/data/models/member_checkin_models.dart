// ignore_for_file: curly_braces_in_flow_control_structures

class MemberCheckinPreviewModel {
  const MemberCheckinPreviewModel({
    required this.eligible,
    required this.card,
    required this.member,
    required this.membership,
    this.lastCheckin,
  });

  final bool eligible;
  final RfidCardPreviewModel card;
  final MemberPreviewModel member;
  final MembershipPreviewModel membership;
  final String? lastCheckin;

  factory MemberCheckinPreviewModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>();
    if (map == null) {
      throw const FormatException('Preview check-in tidak valid.');
    }
    final last = (map['last_checkin'] as Map?)?.cast<String, dynamic>();
    return MemberCheckinPreviewModel(
      eligible: map['eligible'] == true,
      card: RfidCardPreviewModel.fromJson(map['card']),
      member: MemberPreviewModel.fromJson(map['member']),
      membership: MembershipPreviewModel.fromJson(map['membership']),
      lastCheckin: last?['tanggal_checkin']?.toString(),
    );
  }
}

class RfidCardPreviewModel {
  const RfidCardPreviewModel({
    required this.id,
    required this.uid,
    required this.status,
  });

  final int id;
  final String uid, status;

  factory RfidCardPreviewModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>();
    if (map == null) {
      throw const FormatException('Data kartu RFID tidak valid.');
    }
    return RfidCardPreviewModel(
      id: (map['id_rfid_cards'] as num?)?.toInt() ?? 0,
      uid: '${map['uuid_kartu'] ?? ''}',
      status: '${map['status_kartu'] ?? ''}',
    );
  }
}

class MemberPreviewModel {
  const MemberPreviewModel({
    required this.id,
    required this.code,
    required this.name,
    required this.status,
  });

  final int id;
  final String code, name, status;

  factory MemberPreviewModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>();
    if (map == null) {
      throw const FormatException('Data member tidak valid.');
    }
    return MemberPreviewModel(
      id: (map['id_member'] as num?)?.toInt() ?? 0,
      code: '${map['kode_member'] ?? ''}',
      name: '${map['nama_member'] ?? ''}',
      status: '${map['status_member'] ?? ''}',
    );
  }
}

class MembershipPreviewModel {
  const MembershipPreviewModel({
    required this.id,
    required this.status,
    required this.startDate,
    required this.endDate,
  });

  final int id;
  final String status;
  final String? startDate, endDate;

  factory MembershipPreviewModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>();
    if (map == null) {
      throw const FormatException('Data membership tidak valid.');
    }
    return MembershipPreviewModel(
      id: (map['id_membership'] as num?)?.toInt() ?? 0,
      status: '${map['status_membership'] ?? ''}',
      startDate: map['tanggal_mulai']?.toString(),
      endDate: map['tanggal_berakhir']?.toString(),
    );
  }
}

class MemberCheckinModel {
  const MemberCheckinModel({
    required this.id,
    required this.code,
    required this.memberId,
    required this.cardId,
    required this.checkedInAt,
    this.member,
    this.card,
  });

  final int id, memberId, cardId;
  final String code;
  final String? checkedInAt;
  final Map<String, dynamic>? member, card;

  factory MemberCheckinModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>();
    if (map == null) {
      throw const FormatException('Hasil check-in tidak valid.');
    }
    return MemberCheckinModel(
      id: (map['id_member_checkins'] as num?)?.toInt() ?? 0,
      code: '${map['kode_member_checkins'] ?? ''}',
      memberId: (map['id_member'] as num?)?.toInt() ?? 0,
      cardId: (map['id_rfid_cards'] as num?)?.toInt() ?? 0,
      checkedInAt: map['tanggal_checkin']?.toString(),
      member: (map['member'] as Map?)?.cast<String, dynamic>(),
      card: (map['rfid_card'] as Map?)?.cast<String, dynamic>(),
    );
  }
}

class MemberCheckinHistoryModel {
  const MemberCheckinHistoryModel({
    required this.id,
    required this.code,
    required this.operatorId,
    required this.memberId,
    required this.cardId,
    required this.checkedInAt,
    this.member,
    this.card,
    this.operatorName,
  });
  final int id, operatorId, memberId, cardId;
  final String code;
  final String? checkedInAt, operatorName;
  final Map<String, dynamic>? member, card;

  factory MemberCheckinHistoryModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>();
    if (map == null)
      throw const FormatException('Riwayat check-in tidak valid.');
    final user = (map['pengguna'] as Map?)?.cast<String, dynamic>();
    return MemberCheckinHistoryModel(
      id: (map['id_member_checkins'] as num?)?.toInt() ?? 0,
      code: '${map['kode_member_checkins'] ?? ''}',
      operatorId: (map['id_pengguna'] as num?)?.toInt() ?? 0,
      memberId: (map['id_member'] as num?)?.toInt() ?? 0,
      cardId: (map['id_rfid_cards'] as num?)?.toInt() ?? 0,
      checkedInAt: map['tanggal_checkin']?.toString(),
      member: (map['member'] as Map?)?.cast<String, dynamic>(),
      card: (map['rfid_card'] as Map?)?.cast<String, dynamic>(),
      operatorName: user?['nama_lengkap']?.toString(),
    );
  }
}

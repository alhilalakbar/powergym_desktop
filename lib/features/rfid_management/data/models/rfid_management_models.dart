// ignore_for_file: curly_braces_in_flow_control_structures

import 'package:powergym_desktop/shared/models/pagination.dart';

class RfidCardModel {
  const RfidCardModel({
    required this.id,
    required this.memberId,
    required this.uid,
    required this.issuedAt,
    required this.status,
    this.deactivatedAt,
    this.inactiveReason,
    this.member,
  });

  final int id, memberId;
  final String uid, status;
  final String? issuedAt, deactivatedAt, inactiveReason;
  final Map<String, dynamic>? member;

  factory RfidCardModel.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>();
    if (map == null)
      throw const FormatException('Data kartu RFID tidak valid.');
    return RfidCardModel(
      id: (map['id_rfid_cards'] as num?)?.toInt() ?? 0,
      memberId: (map['id_member'] as num?)?.toInt() ?? 0,
      uid: '${map['uuid_kartu'] ?? ''}',
      issuedAt: map['tanggal_terbit']?.toString(),
      status: '${map['status_kartu'] ?? ''}',
      deactivatedAt: map['tanggal_dinonaktifkan']?.toString(),
      inactiveReason: map['alasan_nonaktif']?.toString(),
      member: (map['member'] as Map?)?.cast<String, dynamic>(),
    );
  }
}

class RfidCardListResult {
  const RfidCardListResult(this.items, this.meta);
  final List<RfidCardModel> items;
  final PaginationMeta meta;
}

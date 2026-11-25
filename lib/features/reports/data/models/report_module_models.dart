import 'package:powergym_desktop/shared/models/pagination.dart';

class MembershipReportData {
  const MembershipReportData({
    required this.summary,
    required this.distribution,
    required this.transactions,
    required this.meta,
  });
  final Map<String, dynamic> summary;
  final List<Map<String, dynamic>> distribution, transactions;
  final PaginationMeta meta;
  factory MembershipReportData.fromJson(Object? value, Object? meta) {
    final map = (value as Map?)?.cast<String, dynamic>() ?? const {};
    return MembershipReportData(
      summary: (map['summary'] as Map?)?.cast<String, dynamic>() ?? const {},
      distribution: _maps(map['distribution']),
      transactions: _maps(map['transactions']),
      meta: PaginationMeta.fromJson(meta),
    );
  }
}

class CheckinReportData {
  const CheckinReportData({
    required this.summary,
    required this.daily,
    required this.busyHours,
    required this.topMembers,
    required this.rows,
    required this.meta,
  });
  final Map<String, dynamic> summary;
  final List<Map<String, dynamic>> daily, busyHours, topMembers, rows;
  final PaginationMeta meta;
  factory CheckinReportData.fromJson(Object? value, Object? meta) {
    final map = (value as Map?)?.cast<String, dynamic>() ?? const {};
    return CheckinReportData(
      summary: (map['summary'] as Map?)?.cast<String, dynamic>() ?? const {},
      daily: _maps(map['daily']),
      busyHours: _maps(map['busy_hours']),
      topMembers: _maps(map['top_members']),
      rows: _maps(map['data']),
      meta: PaginationMeta.fromJson(meta),
    );
  }
}

class InventoryReportData {
  const InventoryReportData({
    required this.summary,
    required this.rows,
    required this.meta,
  });
  final Map<String, dynamic> summary;
  final List<Map<String, dynamic>> rows;
  final PaginationMeta meta;
  factory InventoryReportData.fromJson(Object? value, Object? meta) {
    final map = (value as Map?)?.cast<String, dynamic>() ?? const {};
    return InventoryReportData(
      summary: (map['summary'] as Map?)?.cast<String, dynamic>() ?? const {},
      rows: _maps(map['data']),
      meta: PaginationMeta.fromJson(meta),
    );
  }
}

List<Map<String, dynamic>> _maps(Object? value) =>
    (value is List ? value : const [])
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();

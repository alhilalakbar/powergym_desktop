import 'package:powergym_desktop/core/exceptions/app_exception.dart';

Map<String, dynamic> reportMap(Object? value, String label) {
  if (value is Map) return value.cast<String, dynamic>();
  throw MalformedResponseException('$label tidak valid.');
}

String reportString(Object? value) => value?.toString() ?? '';

double? reportNumber(Object? value) {
  if (value == null) return null;
  return value is num ? value.toDouble() : double.tryParse(value.toString());
}

int reportInt(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

class ReportSummary {
  const ReportSummary({
    required this.period,
    required this.totalRevenue,
    required this.productRevenue,
    required this.membershipRevenue,
    required this.visitRevenue,
    required this.totalHpp,
    required this.productProfit,
    required this.hppComplete,
    required this.successfulSalesWithNullHpp,
    required this.transactionCounts,
    required this.membersWithPayment,
    required this.nonMemberVisits,
    required this.productUnitsSold,
  });

  final ReportPeriodInfo? period;
  final double? totalRevenue, productRevenue, membershipRevenue, visitRevenue;
  final double? totalHpp, productProfit;
  final bool hppComplete;
  final int successfulSalesWithNullHpp, membersWithPayment, nonMemberVisits;
  final int productUnitsSold;
  final Map<String, dynamic> transactionCounts;

  factory ReportSummary.fromJson(Object? value) {
    final map = reportMap(value, 'Summary laporan');
    return ReportSummary(
      period: map['period'] == null
          ? null
          : ReportPeriodInfo.fromJson(map['period']),
      totalRevenue: reportNumber(map['total_revenue']),
      productRevenue: reportNumber(map['product_revenue']),
      membershipRevenue: reportNumber(map['membership_revenue']),
      visitRevenue: reportNumber(map['visit_revenue']),
      totalHpp: reportNumber(map['total_hpp']),
      productProfit: reportNumber(map['product_profit']),
      hppComplete: map['hpp_complete'] as bool? ?? false,
      successfulSalesWithNullHpp: reportInt(
        map['successful_sales_with_null_hpp'],
      ),
      transactionCounts: map['transaction_counts'] is Map
          ? (map['transaction_counts'] as Map).cast<String, dynamic>()
          : const {},
      membersWithPayment: reportInt(map['members_with_payment']),
      nonMemberVisits: reportInt(map['non_member_visits']),
      productUnitsSold: reportInt(map['product_units_sold']),
    );
  }
}

class ExportHistoryItem {
  const ExportHistoryItem({
    required this.id,
    required this.owner,
    required this.format,
    required this.period,
    required this.category,
    required this.module,
    required this.sections,
    required this.exportedAt,
  });
  final int id;
  final String owner, format, category, module, exportedAt;
  final ReportPeriodInfo? period;
  final List<String> sections;
  factory ExportHistoryItem.fromJson(Object? value) {
    final map = reportMap(value, 'Riwayat export');
    return ExportHistoryItem(
      id: reportInt(map['id']),
      owner: _exportOwner(map['owner']),
      format: reportString(map['format']),
      period: map['period'] == null
          ? null
          : ReportPeriodInfo.fromJson(map['period']),
      category: _exportCategory(map['category']),
      module: reportString(map['module']).isNotEmpty
          ? reportString(map['module'])
          : _exportModule(map['category']),
      sections:
          (map['report_sections'] is List
                  ? (map['report_sections'] as List)
                  : const [])
              .map((e) => e.toString())
              .toList(),
      exportedAt: reportString(map['exported_at']),
    );
  }
}

String _exportOwner(Object? value) {
  if (value is Map) return reportString(value['name']);
  return reportString(value);
}

String _exportCategory(Object? value) {
  final raw = value is Map ? value['value'] : value;
  return switch (raw?.toString()) {
    'all' => 'Semua laporan',
    'sales' => 'Penjualan',
    'membership' => 'Membership',
    'visits' => 'Kunjungan',
    _ => reportString(raw),
  };
}

String _exportModule(Object? value) {
  final raw = value is Map ? value['module'] : null;
  return switch (raw?.toString()) {
    'sales' => 'Penjualan',
    'revenue' => 'Pendapatan',
    'membership' => 'Membership',
    'inventory' => 'Persediaan',
    _ => 'Laporan lama',
  };
}

class ReportPeriodInfo {
  const ReportPeriodInfo({
    required this.start,
    required this.end,
    this.timezone,
  });
  final String start, end;
  final String? timezone;

  factory ReportPeriodInfo.fromJson(Object? value) {
    final map = reportMap(value, 'Periode laporan');
    return ReportPeriodInfo(
      start: reportString(map['start']),
      end: reportString(map['end']),
      timezone: map['timezone']?.toString(),
    );
  }
}

import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/shared/models/pagination.dart';
import 'package:powergym_desktop/features/reports/data/models/report_models.dart';
import 'package:powergym_desktop/features/reports/data/models/report_module_models.dart';

class ReportRepository {
  ReportRepository(this.api);
  final ApiClient api;

  Future<MembershipReportData> membership({
    String? start,
    String? end,
    int page = 1,
    String? status,
    String? search,
  }) async {
    final response = await api.get<Object?>(
      'reports/membership',
      queryParameters: {
        ..._period(start, end),
        'page': page,
        'per_page': 20,
        ...?status == null ? null : {'status': status},
        ...?search == null || search.isEmpty ? null : {'search': search},
      },
    );
    return MembershipReportData.fromJson(response.data, response.meta);
  }

  Future<CheckinReportData> checkins({
    String? start,
    String? end,
    int page = 1,
    int? memberId,
    int? operatorId,
    int? rfidId,
  }) async {
    final response = await api.get<Object?>(
      'reports/checkins',
      queryParameters: {
        ..._period(start, end),
        'page': page,
        'per_page': 20,
        ...?memberId == null ? null : {'id_member': memberId},
        ...?operatorId == null ? null : {'id_pengguna': operatorId},
        ...?rfidId == null ? null : {'id_rfid_cards': rfidId},
      },
    );
    return CheckinReportData.fromJson(response.data, response.meta);
  }

  Future<InventoryReportData> inventory({
    int page = 1,
    String? search,
    int? categoryId,
  }) async {
    final response = await api.get<Object?>(
      'reports/inventory',
      queryParameters: {
        'page': page,
        'per_page': 20,
        ...?search == null || search.isEmpty ? null : {'search': search},
        ...?categoryId == null ? null : {'id_kategori_produk': categoryId},
      },
    );
    return InventoryReportData.fromJson(response.data, response.meta);
  }

  Future<BinaryResponse> moduleExport({
    required String module,
    required String format,
    String? start,
    String? end,
    int? memberId,
    int? operatorId,
    int? rfidId,
  }) => api.getBinary(
    'reports/$module/export/$format?${Uri(queryParameters: {
      ...?start == null ? null : {'start': start},
      ...?end == null ? null : {'end': end},
      ...?memberId == null ? null : {'id_member': '$memberId'},
      ...?operatorId == null ? null : {'id_pengguna': '$operatorId'},
      ...?rfidId == null ? null : {'id_rfid_cards': '$rfidId'},
    }).query}',
  );

  Map<String, dynamic> _period(String? start, String? end) => {
    ...?start == null ? null : {'start': start},
    ...?end == null ? null : {'end': end},
  };

  Future<ReportSummary> summary({String? start, String? end}) async {
    final response = await api.get<Object?>(
      'reports/summary',
      queryParameters: _period(start, end),
    );
    return ReportSummary.fromJson(response.data);
  }

  Future<List<RevenueTrendItem>> trends({
    required String period,
    required String start,
    required String end,
  }) async {
    final response = await api.get<List<Object?>>(
      'reports/trends',
      queryParameters: {'period': period, 'start': start, 'end': end},
      decoder: (data) => (data as List).toList(),
    );
    return (response.data ?? const []).map(RevenueTrendItem.fromJson).toList();
  }

  Future<RevenueComparison> comparison({
    required String period,
    required String start,
    required String end,
  }) async {
    final response = await api.get<Object?>(
      'reports/comparison',
      queryParameters: {'period': period, 'start': start, 'end': end},
    );
    return RevenueComparison.fromJson(response.data);
  }

  Future<PageResult<ProductAnalysisItem>> products({
    String? start,
    String? end,
    int page = 1,
    int perPage = 20,
  }) async {
    final response = await api.get<List<Object?>>(
      'reports/products',
      queryParameters: {
        ..._period(start, end),
        'page': page,
        'per_page': perPage,
      },
      decoder: (data) => (data as List).toList(),
    );
    return PageResult(
      (response.data ?? const []).map(ProductAnalysisItem.fromJson).toList(),
      PaginationMeta.fromJson(response.meta),
    );
  }

  Future<Map<String, List<PaymentMethodItem>>> paymentMethods({
    String? start,
    String? end,
  }) async {
    final response = await api.get<Object?>(
      'reports/payment-methods',
      queryParameters: _period(start, end),
    );
    final map = reportMap(response.data, 'Metode pembayaran');
    return map.map(
      (key, value) => MapEntry(
        key,
        (value is List ? value : const [])
            .map(PaymentMethodItem.fromJson)
            .toList(),
      ),
    );
  }

  Future<PageResult<ReportTransaction>> transactions({
    required String category,
    String status = 'semua',
    String? search,
    String? start,
    String? end,
    int page = 1,
    int perPage = 20,
  }) async {
    final response = await api.get<List<Object?>>(
      'reports/transactions',
      queryParameters: {
        'category': category,
        'status': status,
        'page': page,
        'per_page': perPage,
        ..._period(start, end),
        if (search != null && search.isNotEmpty) 'search': search,
      },
      decoder: (data) => (data as List).toList(),
    );
    return PageResult(
      (response.data ?? const []).map(ReportTransaction.fromJson).toList(),
      PaginationMeta.fromJson(response.meta),
    );
  }

  Future<BinaryResponse> export({
    required String format,
    String module = 'revenue',
    required String category,
    String? start,
    String? end,
  }) {
    return api.getBinary(
      'reports/sales/export/$format?start=${start ?? ''}&end=${end ?? ''}&module=$module&category=$category&sections[]=summary&sections[]=trend&sections[]=comparison&sections[]=products&sections[]=payment_methods&sections[]=transactions',
    );
  }

  Future<PageResult<ExportHistoryItem>> exportHistory({
    int page = 1,
    int perPage = 10,
  }) async {
    final response = await api.get<List<Object?>>(
      'reports/exports',
      queryParameters: {'page': page, 'per_page': perPage},
      decoder: (data) => (data as List).toList(),
    );
    return PageResult(
      (response.data ?? const []).map(ExportHistoryItem.fromJson).toList(),
      PaginationMeta.fromJson(response.meta),
    );
  }
}

class RevenueTrendItem {
  const RevenueTrendItem({
    required this.period,
    required this.productRevenue,
    required this.membershipRevenue,
    required this.visitRevenue,
    required this.totalRevenue,
  });
  final String period;
  final double? productRevenue, membershipRevenue, visitRevenue, totalRevenue;
  factory RevenueTrendItem.fromJson(Object? value) {
    final map = reportMap(value, 'Trend revenue');
    return RevenueTrendItem(
      period: reportString(map['period']),
      productRevenue: reportNumber(map['product_revenue']),
      membershipRevenue: reportNumber(map['membership_revenue']),
      visitRevenue: reportNumber(map['visit_revenue']),
      totalRevenue: reportNumber(map['total_revenue']),
    );
  }
}

class RevenueComparison {
  const RevenueComparison({
    required this.period,
    required this.current,
    required this.previous,
    required this.difference,
    required this.percentageChange,
    required this.direction,
  });
  final String period, direction;
  final double? current, previous, difference, percentageChange;
  factory RevenueComparison.fromJson(Object? value) {
    final map = reportMap(value, 'Comparison revenue');
    double? read(String key) => reportNumber(map[key]);
    return RevenueComparison(
      period: reportString(map['period']),
      current: read('current'),
      previous: read('previous'),
      difference: read('difference'),
      percentageChange: read('percentage_change'),
      direction: reportString(map['direction']),
    );
  }
}

class ProductAnalysisItem {
  const ProductAnalysisItem({
    required this.id,
    required this.code,
    required this.name,
    required this.unitsSold,
    required this.revenue,
    required this.hpp,
    required this.hppComplete,
    required this.profit,
  });
  final int id, unitsSold;
  final String code, name;
  final double? revenue, hpp, profit;
  final bool hppComplete;
  factory ProductAnalysisItem.fromJson(Object? value) {
    final map = reportMap(value, 'Analisis produk');
    return ProductAnalysisItem(
      id: reportInt(map['id_produk']),
      code: reportString(map['kode_produk']),
      name: reportString(map['nama_produk']),
      unitsSold: reportInt(map['units_sold']),
      revenue: reportNumber(map['revenue']),
      hpp: reportNumber(map['hpp']),
      hppComplete: map['hpp_complete'] as bool? ?? false,
      profit: reportNumber(map['profit']),
    );
  }
}

class PaymentMethodItem {
  const PaymentMethodItem({
    required this.method,
    required this.successfulTransactions,
    required this.amount,
    required this.percentage,
  });
  final String method;
  final int successfulTransactions;
  final double? amount, percentage;
  factory PaymentMethodItem.fromJson(Object? value) {
    final map = reportMap(value, 'Metode pembayaran');
    return PaymentMethodItem(
      method: reportString(map['method']),
      successfulTransactions: reportInt(map['successful_transactions']),
      amount: reportNumber(map['amount']),
      percentage: reportNumber(map['percentage']),
    );
  }
}

class ReportTransaction {
  const ReportTransaction({
    required this.id,
    required this.code,
    required this.amount,
    required this.method,
    required this.status,
    required this.paidAt,
    this.memberCode,
    this.memberName,
  });
  final int id;
  final String code, method, status;
  final double? amount;
  final String? paidAt, memberCode, memberName;
  factory ReportTransaction.fromJson(Object? value) {
    final map = reportMap(value, 'Transaksi laporan');
    return ReportTransaction(
      id: reportInt(map['id']),
      code: reportString(map['code']),
      amount: reportNumber(map['amount']),
      method: reportString(map['method']),
      status: reportString(map['status']),
      paidAt: map['paid_at']?.toString(),
      memberCode: map['kode_member']?.toString(),
      memberName: map['nama_member']?.toString(),
    );
  }
}

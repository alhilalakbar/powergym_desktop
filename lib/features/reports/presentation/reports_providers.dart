import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/network_providers.dart';
import '../../../shared/models/pagination.dart';
import '../data/report_models.dart';
import '../data/report_repository.dart';

final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => ReportRepository(ref.watch(apiClientProvider)),
);

class ReportQuery {
  const ReportQuery({this.start, this.end, this.trendPeriod = 'custom'});
  final String? start, end;
  final String trendPeriod;
  ReportQuery copyWith({String? start, String? end, String? trendPeriod}) =>
      ReportQuery(
        start: start ?? this.start,
        end: end ?? this.end,
        trendPeriod: trendPeriod ?? this.trendPeriod,
      );
  @override
  bool operator ==(Object other) =>
      other is ReportQuery &&
      other.start == start &&
      other.end == end &&
      other.trendPeriod == trendPeriod;
  @override
  int get hashCode => Object.hash(start, end, trendPeriod);
}

final reportSummaryProvider = FutureProvider.autoDispose
    .family<ReportSummary, ReportQuery>(
      (ref, query) => ref
          .watch(reportRepositoryProvider)
          .summary(start: query.start, end: query.end),
    );

final reportTrendsProvider = FutureProvider.autoDispose
    .family<List<RevenueTrendItem>, ReportQuery>(
      (ref, query) => ref
          .watch(reportRepositoryProvider)
          .trends(
            period: query.trendPeriod,
            start: query.start!,
            end: query.end!,
          ),
    );

final reportComparisonProvider = FutureProvider.autoDispose
    .family<RevenueComparison, ReportQuery>(
      (ref, query) => ref
          .watch(reportRepositoryProvider)
          .comparison(
            period: query.trendPeriod,
            start: query.start!,
            end: query.end!,
          ),
    );

final reportProductsProvider = FutureProvider.autoDispose
    .family<PageResult<ProductAnalysisItem>, ProductReportQuery>(
      (ref, query) => ref
          .watch(reportRepositoryProvider)
          .products(start: query.start, end: query.end, page: query.page),
    );

class ProductReportQuery {
  const ProductReportQuery({this.start, this.end, this.page = 1});
  final String? start, end;
  final int page;
  @override
  bool operator ==(Object other) =>
      other is ProductReportQuery &&
      other.start == start &&
      other.end == end &&
      other.page == page;
  @override
  int get hashCode => Object.hash(start, end, page);
}

final reportPaymentMethodsProvider = FutureProvider.autoDispose
    .family<Map<String, List<PaymentMethodItem>>, ReportQuery>(
      (ref, query) => ref
          .watch(reportRepositoryProvider)
          .paymentMethods(start: query.start, end: query.end),
    );

class ReportTransactionQuery {
  const ReportTransactionQuery({
    required this.category,
    this.status = 'semua',
    this.search = '',
    this.start,
    this.end,
    this.page = 1,
  });
  final String category, status, search;
  final String? start, end;
  final int page;
  @override
  bool operator ==(Object other) =>
      other is ReportTransactionQuery &&
      other.category == category &&
      other.status == status &&
      other.search == search &&
      other.start == start &&
      other.end == end &&
      other.page == page;
  @override
  int get hashCode => Object.hash(category, status, search, start, end, page);
}

final reportTransactionsProvider = FutureProvider.autoDispose
    .family<PageResult<ReportTransaction>, ReportTransactionQuery>(
      (ref, query) => ref
          .watch(reportRepositoryProvider)
          .transactions(
            category: query.category,
            status: query.status,
            search: query.search,
            start: query.start,
            end: query.end,
            page: query.page,
          ),
    );

final reportExportHistoryProvider = FutureProvider.autoDispose
    .family<PageResult<ExportHistoryItem>, int>(
      (ref, page) => ref
          .watch(reportRepositoryProvider)
          .exportHistory(page: page, perPage: 10),
    );

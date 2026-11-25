import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/network/network_providers.dart';
import 'package:powergym_desktop/shared/models/pagination.dart';
import 'package:powergym_desktop/features/reports/data/models/report_models.dart';
import 'package:powergym_desktop/features/reports/data/repositories/report_repository.dart';
import 'package:powergym_desktop/features/reports/data/models/report_module_models.dart';
import 'package:powergym_desktop/features/master_data/data/repositories/master_data_repository.dart';
import 'package:powergym_desktop/features/master_data/presentation/providers/master_data_providers.dart';
import 'package:powergym_desktop/features/user_management/data/repositories/user_management_repository.dart';
import 'package:powergym_desktop/features/rfid_management/data/repositories/rfid_management_repository.dart';
import 'package:powergym_desktop/features/membership_transactions/data/repositories/membership_transaction_repository.dart';

final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => ReportRepository(ref.watch(apiClientProvider)),
);

class ReportQuery {
  const ReportQuery({
    this.start,
    this.end,
    this.trendPeriod = 'custom',
    this.page = 1,
  });
  final String? start, end;
  final String trendPeriod;
  final int page;
  ReportQuery copyWith({String? start, String? end, String? trendPeriod}) =>
      ReportQuery(
        start: start ?? this.start,
        end: end ?? this.end,
        trendPeriod: trendPeriod ?? this.trendPeriod,
        page: page,
      );
  @override
  bool operator ==(Object other) =>
      other is ReportQuery &&
      other.start == start &&
      other.end == end &&
      other.trendPeriod == trendPeriod &&
      other.page == page;
  @override
  int get hashCode => Object.hash(start, end, trendPeriod, page);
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

final membershipReportProvider = FutureProvider.autoDispose
    .family<MembershipReportData, ReportQuery>(
      (ref, query) => ref
          .watch(reportRepositoryProvider)
          .membership(start: query.start, end: query.end, page: query.page),
    );
final checkinReportProvider = FutureProvider.autoDispose
    .family<CheckinReportData, CheckinReportQuery>(
      (ref, query) => ref
          .watch(reportRepositoryProvider)
          .checkins(
            start: query.start,
            end: query.end,
            page: query.page,
            memberId: query.memberId,
            operatorId: query.operatorId,
            rfidId: query.rfidId,
          ),
    );
final inventoryReportProvider = FutureProvider.autoDispose
    .family<InventoryReportData, int>(
      (ref, page) => ref.watch(reportRepositoryProvider).inventory(page: page),
    );

final checkinMasterDataRepositoryProvider = Provider<MasterDataRepository>(
  (ref) => ref.watch(masterDataRepositoryProvider),
);
final checkinUserRepositoryProvider = Provider<UserManagementRepository>(
  (ref) => UserManagementRepository(ref.watch(apiClientProvider)),
);
final checkinRfidRepositoryProvider = Provider<RfidManagementRepository>(
  (ref) => RfidManagementRepository(ref.watch(apiClientProvider)),
);
final checkinRfidResolverProvider = Provider<MembershipTransactionRepository>(
  (ref) => MembershipTransactionRepository(ref.watch(apiClientProvider)),
);

class CheckinReportQuery {
  const CheckinReportQuery({
    required this.start,
    required this.end,
    this.page = 1,
    this.memberId,
    this.operatorId,
    this.rfidId,
  });
  final String start, end;
  final int page;
  final int? memberId, operatorId, rfidId;
  @override
  bool operator ==(Object other) =>
      other is CheckinReportQuery &&
      other.start == start &&
      other.end == end &&
      other.page == page &&
      other.memberId == memberId &&
      other.operatorId == operatorId &&
      other.rfidId == rfidId;
  @override
  int get hashCode =>
      Object.hash(start, end, page, memberId, operatorId, rfidId);
}

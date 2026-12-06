import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/network/network_providers.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/master_data/presentation/pages/master_data_page.dart';
import 'package:powergym_desktop/features/purchasing_reports/data/models/purchasing_report_models.dart';
import 'package:powergym_desktop/features/purchasing_reports/data/repositories/purchasing_report_repository.dart';

final purchasingReportRepositoryProvider = Provider<PurchasingReportRepository>(
  (ref) => PurchasingReportRepository(ref.watch(apiClientProvider)),
);

class PurchasingReportFilter {
  const PurchasingReportFilter({
    this.page = 1,
    this.dateFrom,
    this.dateTo,
    this.search,
    this.receiptStatus,
    this.paymentStatus,
    this.purchaseStatus,
    this.supplierId,
    this.requestId,
  });
  final int page;
  final String? dateFrom,
      dateTo,
      search,
      receiptStatus,
      paymentStatus,
      purchaseStatus;
  final int? supplierId, requestId;
  PurchasingReportFilter copyWith({
    int? page,
    String? dateFrom,
    String? dateTo,
    String? search,
    String? receiptStatus,
    String? paymentStatus,
    String? purchaseStatus,
    int? supplierId,
    int? requestId,
    bool clearDateFrom = false,
    bool clearDateTo = false,
    bool clearSearch = false,
    bool clearReceiptStatus = false,
    bool clearPaymentStatus = false,
    bool clearPurchaseStatus = false,
  }) => PurchasingReportFilter(
    page: page ?? this.page,
    dateFrom: clearDateFrom ? null : dateFrom ?? this.dateFrom,
    dateTo: clearDateTo ? null : dateTo ?? this.dateTo,
    search: clearSearch ? null : search ?? this.search,
    receiptStatus: clearReceiptStatus
        ? null
        : receiptStatus ?? this.receiptStatus,
    paymentStatus: clearPaymentStatus
        ? null
        : paymentStatus ?? this.paymentStatus,
    purchaseStatus: clearPurchaseStatus
        ? null
        : purchaseStatus ?? this.purchaseStatus,
    supplierId: supplierId ?? this.supplierId,
    requestId: requestId ?? this.requestId,
  );
}

final purchasingReportListProvider = FutureProvider.autoDispose
    .family<PageResult<PurchasingReportModel>, PurchasingReportFilter>(
      (ref, filter) => ref
          .watch(purchasingReportRepositoryProvider)
          .list(
            page: filter.page,
            dateFrom: filter.dateFrom,
            dateTo: filter.dateTo,
            search: filter.search,
            receiptStatus: filter.receiptStatus,
            paymentStatus: filter.paymentStatus,
            purchaseStatus: filter.purchaseStatus,
            supplierId: filter.supplierId,
            requestId: filter.requestId,
          ),
    );

final purchasingReportDetailProvider = FutureProvider.autoDispose
    .family<PurchasingReportModel, int>(
      (ref, id) => ref.watch(purchasingReportRepositoryProvider).detail(id),
    );

final purchasingReportSupplierProvider = FutureProvider.autoDispose((ref) {
  return ref.watch(masterDataRepositoryProvider).suppliers(page: 1);
});

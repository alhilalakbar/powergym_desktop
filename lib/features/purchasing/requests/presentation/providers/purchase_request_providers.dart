import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/network/network_providers.dart';
import 'package:powergym_desktop/features/purchasing/requests/data/repositories/purchase_request_repository.dart';
import 'package:powergym_desktop/features/purchasing/requests/presentation/selection/purchase_request_selection.dart';
import 'package:powergym_desktop/shared/selection/selection_data_source.dart';
import 'package:powergym_desktop/features/purchasing/requests/data/models/purchase_request_models.dart';
import 'package:powergym_desktop/shared/models/pagination.dart';

final purchaseRequestRepositoryProvider = Provider(
  (ref) => PurchaseRequestRepository(ref.watch(apiClientProvider)),
);

final purchaseRequestSelectionDataSourceProvider =
    Provider<SelectionDataSource<PurchaseRequestModel>>(
      (ref) => PurchaseRequestSelectionDataSource(
        ref.watch(purchaseRequestRepositoryProvider),
      ),
    );

class PurchaseRequestListFilter {
  const PurchaseRequestListFilter({
    this.page = 1,
    this.status,
    this.search = '',
    this.lifecycle = 'berjalan',
  });

  final int page;
  final String? status;
  final String search;
  final String lifecycle;

  @override
  bool operator ==(Object other) =>
      other is PurchaseRequestListFilter &&
      other.page == page &&
      other.status == status &&
      other.search == search &&
      other.lifecycle == lifecycle;

  @override
  int get hashCode => Object.hash(page, status, search, lifecycle);

  PurchaseRequestListFilter copyWith({
    int? page,
    String? status,
    String? search,
    String? lifecycle,
    bool clearStatus = false,
  }) => PurchaseRequestListFilter(
    page: page ?? this.page,
    status: clearStatus ? null : status ?? this.status,
    search: search ?? this.search,
    lifecycle: lifecycle ?? this.lifecycle,
  );
}

final purchaseRequestListProvider = FutureProvider.autoDispose
    .family<PageResult<PurchaseRequestModel>, PurchaseRequestListFilter>(
      (ref, filter) => ref
          .watch(purchaseRequestRepositoryProvider)
          .list(
            page: filter.page,
            status: filter.status,
            search: filter.search,
            lifecycle: filter.lifecycle,
          ),
    );

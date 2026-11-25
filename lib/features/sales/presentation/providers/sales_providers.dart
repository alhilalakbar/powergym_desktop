import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/network/network_providers.dart';
import 'package:powergym_desktop/shared/models/pagination.dart';
import 'package:powergym_desktop/features/sales/data/models/sales_models.dart';
import 'package:powergym_desktop/features/sales/data/repositories/sales_repository.dart';

final salesRepositoryProvider = Provider<SalesRepository>(
  (ref) => SalesRepository(ref.watch(apiClientProvider)),
);

class SalesListFilter {
  const SalesListFilter({this.page = 1, this.status, this.method, this.search});
  final int page;
  final String? status, method;
  final String? search;

  @override
  bool operator ==(Object other) =>
      other is SalesListFilter &&
      other.page == page &&
      other.status == status &&
      other.method == method &&
      other.search == search;

  @override
  int get hashCode => Object.hash(page, status, method, search);
}

final salesListProvider = FutureProvider.autoDispose
    .family<PageResult<SaleModel>, SalesListFilter>((ref, filter) {
      return ref
          .watch(salesRepositoryProvider)
          .sales(
            page: filter.page,
            status: filter.status,
            method: filter.method,
            search: filter.search,
          );
    });

final saleDetailProvider = FutureProvider.autoDispose.family<SaleModel, int>(
  (ref, id) => ref.watch(salesRepositoryProvider).sale(id),
);

class SalesMutationState {
  const SalesMutationState({this.busy = false, this.error});
  final bool busy;
  final Object? error;
}

final salesMutationProvider =
    NotifierProvider.autoDispose<SalesMutationController, SalesMutationState>(
      SalesMutationController.new,
    );

class SalesMutationController extends Notifier<SalesMutationState> {
  @override
  SalesMutationState build() => const SalesMutationState();

  Future<T> _run<T>(Future<T> Function() action) async {
    if (state.busy) throw StateError('Operasi penjualan sedang diproses.');
    final keepAlive = ref.keepAlive();
    state = const SalesMutationState(busy: true);
    try {
      final result = await action();
      if (ref.mounted) state = const SalesMutationState();
      return result;
    } catch (error) {
      if (ref.mounted) state = SalesMutationState(error: error);
      rethrow;
    } finally {
      keepAlive.close();
    }
  }

  Future<SaleModel> create({
    required String method,
    required List<Map<String, int>> details,
  }) async {
    final result = await _run(
      () => ref
          .read(salesRepositoryProvider)
          .createSale(method: method, details: details),
    );
    _invalidate(result.id);
    return result;
  }

  Future<SaleModel> uploadProof(int id, {required String filePath}) async {
    final result = await _run(
      () =>
          ref.read(salesRepositoryProvider).uploadProof(id, filePath: filePath),
    );
    _invalidate(id);
    return result;
  }

  Future<SaleModel> confirm(int id) async {
    final result = await _run(
      () => ref.read(salesRepositoryProvider).confirmSale(id),
    );
    _invalidate(id);
    return result;
  }

  Future<SaleModel> cancel(int id) async {
    final result = await _run(
      () => ref.read(salesRepositoryProvider).cancelSale(id),
    );
    _invalidate(id);
    return result;
  }

  void _invalidate(int id) {
    if (!ref.mounted) return;
    ref.invalidate(salesListProvider);
    ref.invalidate(saleDetailProvider(id));
  }
}

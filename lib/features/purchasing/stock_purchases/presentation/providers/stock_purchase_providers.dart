import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/network/network_providers.dart';
import 'package:powergym_desktop/core/network/idempotency_storage.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_providers.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/master_data/data/repositories/master_data_repository.dart';
import 'package:powergym_desktop/features/purchasing/requests/data/models/purchase_request_models.dart';
import 'package:powergym_desktop/features/purchasing/requests/data/repositories/purchase_request_repository.dart';
import 'package:powergym_desktop/features/purchasing/stock_purchases/data/models/stock_purchase_models.dart';
import 'package:powergym_desktop/features/purchasing/stock_purchases/data/repositories/stock_purchase_repository.dart';

final stockPurchaseRepositoryProvider = Provider<StockPurchaseRepository>(
  (ref) => StockPurchaseRepository(ref.watch(apiClientProvider)),
);
final idempotencyStorageProvider = Provider<IdempotencyStorage>(
  (ref) => IdempotencyStorage(),
);
final pendingPurchaseOperationProvider =
    FutureProvider.autoDispose<PendingIdempotencyOperation?>((ref) {
      final user = ref.watch(authControllerProvider).user;
      if (user == null) return null;
      return ref.read(idempotencyStorageProvider).read(user.idPengguna);
    });

final purchasingMasterDataRepositoryProvider = Provider<MasterDataRepository>(
  (ref) => MasterDataRepository(ref.watch(apiClientProvider)),
);

final approvedPurchaseRequestsProvider = FutureProvider.autoDispose
    .family<PageResult<PurchaseRequestModel>, int>((ref, page) {
      return PurchaseRequestRepository(ref.watch(apiClientProvider))
          .list(page: page, status: 'disetujui');
    });

final activeSuppliersProvider = FutureProvider.autoDispose
    .family<PageResult<SupplierModel>, int>((ref, page) {
      return ref
          .watch(purchasingMasterDataRepositoryProvider)
          .suppliers(page: page);
    });

class StockPurchaseListFilter {
  const StockPurchaseListFilter({
    this.page = 1,
    this.lifecycle = 'berjalan',
    this.receiptStatus,
    this.purchaseStatus,
    this.paymentStatus,
    this.supplierId,
    this.requestId,
    this.search,
  });

  final int page;
  final String lifecycle;
  final String? receiptStatus, purchaseStatus, paymentStatus;
  final int? supplierId, requestId;
  final String? search;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is StockPurchaseListFilter &&
            other.page == page &&
            other.lifecycle == lifecycle &&
            other.receiptStatus == receiptStatus &&
            other.purchaseStatus == purchaseStatus &&
            other.paymentStatus == paymentStatus &&
            other.supplierId == supplierId &&
            other.requestId == requestId &&
            other.search == search;
  }

  @override
  int get hashCode => Object.hash(
    page,
    lifecycle,
    receiptStatus,
    purchaseStatus,
    paymentStatus,
    supplierId,
    requestId,
    search,
  );

  StockPurchaseListFilter copyWith({
    int? page,
    String? lifecycle,
    String? receiptStatus,
    String? purchaseStatus,
    String? paymentStatus,
    int? supplierId,
    int? requestId,
    String? search,
    bool clearReceiptStatus = false,
    bool clearPurchaseStatus = false,
    bool clearPaymentStatus = false,
    bool clearSupplierId = false,
    bool clearRequestId = false,
  }) => StockPurchaseListFilter(
    page: page ?? this.page,
    lifecycle: lifecycle ?? this.lifecycle,
    receiptStatus: clearReceiptStatus
        ? null
        : receiptStatus ?? this.receiptStatus,
    purchaseStatus: clearPurchaseStatus
        ? null
        : purchaseStatus ?? this.purchaseStatus,
    paymentStatus: clearPaymentStatus
        ? null
        : paymentStatus ?? this.paymentStatus,
    supplierId: clearSupplierId ? null : supplierId ?? this.supplierId,
    requestId: clearRequestId ? null : requestId ?? this.requestId,
    search: search ?? this.search,
  );
}

final stockPurchaseListProvider = FutureProvider.autoDispose
    .family<PageResult<StockPurchaseModel>, StockPurchaseListFilter>((
      ref,
      filter,
    ) {
      return ref
          .watch(stockPurchaseRepositoryProvider)
          .list(
            page: filter.page,
            lifecycle: filter.lifecycle,
            receiptStatus: filter.receiptStatus,
            purchaseStatus: filter.purchaseStatus,
            paymentStatus: filter.paymentStatus,
            supplierId: filter.supplierId,
            requestId: filter.requestId,
            search: filter.search,
          );
    });

final stockPurchaseDetailProvider = FutureProvider.autoDispose
    .family<StockPurchaseModel, int>((ref, id) {
      return ref.watch(stockPurchaseRepositoryProvider).detail(id);
    });

class PurchaseReceiptListQuery {
  const PurchaseReceiptListQuery({this.page = 1, this.search});
  final int page;
  final String? search;
  @override
  bool operator ==(Object other) =>
      other is PurchaseReceiptListQuery &&
      other.page == page &&
      other.search == search;
  @override
  int get hashCode => Object.hash(page, search);
}

final purchaseReceiptListProvider = FutureProvider.autoDispose
    .family<PageResult<ReceiptModel>, PurchaseReceiptListQuery>((ref, query) {
      return ref
          .watch(stockPurchaseRepositoryProvider)
          .receipts(page: query.page, search: query.search);
    });

class StockPurchaseMutationState {
  const StockPurchaseMutationState({this.busy = false, this.error});
  final bool busy;
  final Object? error;
}

final stockPurchaseMutationProvider =
    NotifierProvider.autoDispose<
      StockPurchaseMutationController,
      StockPurchaseMutationState
    >(StockPurchaseMutationController.new);

class StockPurchaseMutationController
    extends Notifier<StockPurchaseMutationState> {
  @override
  StockPurchaseMutationState build() => const StockPurchaseMutationState();

  Future<T> _run<T>(Future<T> Function() action) async {
    if (!ref.mounted) {
      throw StateError('Controller pembelian sudah tidak aktif.');
    }
    if (state.busy) throw StateError('Operasi pembelian sedang diproses.');
    // A mutation may outlive the dialog that started it. Keep this
    // auto-dispose provider alive until the request has a known outcome.
    final keepAlive = ref.keepAlive();
    state = const StockPurchaseMutationState(busy: true);
    try {
      final result = await action();
      if (ref.mounted) state = const StockPurchaseMutationState();
      return result;
    } catch (error) {
      if (ref.mounted) state = StockPurchaseMutationState(error: error);
      rethrow;
    } finally {
      keepAlive.close();
    }
  }

  Future<StockPurchaseModel> create({
    required int requestId,
    required int supplierId,
    required String paymentMethod,
    required List<StockPurchaseDetailInput> details,
    required String idempotencyKey,
  }) async {
    if (!ref.mounted) {
      throw StateError('Controller pembelian sudah tidak aktif.');
    }
    final user = ref.read(authControllerProvider).user;
    if (user == null) throw StateError('Sesi pengguna tidak tersedia.');
    final storage = ref.read(idempotencyStorageProvider);
    final repository = ref.read(stockPurchaseRepositoryProvider);
    final requestedPayload = <String, dynamic>{
      'id_permintaan': requestId,
      'id_supplier_produk': supplierId,
      'metode_pembayaran': paymentMethod,
      'details': details.map((detail) => detail.toJson()).toList(),
    };
    final purchase = await _run(() async {
      final existing = await storage.read(user.idPengguna);
      if (existing != null && existing.key != idempotencyKey) {
        throw StateError(
          'Ada operasi pembelian tertunda. Lanjutkan atau batalkan secara eksplisit terlebih dahulu.',
        );
      }
      final payload =
          existing != null &&
              existing.endpoint == 'POST /pembelian-stok' &&
              existing.userId == user.idPengguna &&
              existing.key == idempotencyKey
          ? existing.payload
          : requestedPayload;
      developer.log('pending_write_start', name: 'power_gym.purchase');
      if (existing == null) {
        await storage.write(
          PendingIdempotencyOperation(
            key: idempotencyKey,
            endpoint: 'POST /pembelian-stok',
            userId: user.idPengguna,
            payload: Map<String, dynamic>.from(payload),
            payloadHash: jsonEncode(payload),
            createdAt: DateTime.now().toUtc().toIso8601String(),
          ),
        );
      }
      developer.log('pending_write_complete', name: 'power_gym.purchase');
      developer.log('repository_request_start', name: 'power_gym.purchase');
      return repository.createSnapshot(
        Map<String, dynamic>.from(payload),
        idempotencyKey: idempotencyKey,
      );
    });
    developer.log(
      'response_parsed',
      name: 'power_gym.purchase',
      error: {'idempotency_key': idempotencyKey, 'purchase_id': purchase.id},
    );
    try {
      await storage.clear(user.idPengguna);
    } catch (error, stackTrace) {
      developer.log(
        'pending_clear_failed',
        name: 'power_gym.purchase',
        error: {
          'idempotency_key': idempotencyKey,
          'purchase_id': purchase.id,
          'exception': error.toString(),
        },
        stackTrace: stackTrace,
      );
      rethrow;
    }
    if (ref.mounted) {
      ref.invalidate(pendingPurchaseOperationProvider);
      _invalidate();
    }
    return purchase;
  }

  Future<StockPurchaseModel> resumePending() async {
    if (!ref.mounted) {
      throw StateError('Controller pembelian sudah tidak aktif.');
    }
    final user = ref.read(authControllerProvider).user;
    if (user == null) throw StateError('Sesi pengguna tidak tersedia.');
    final storage = ref.read(idempotencyStorageProvider);
    final repository = ref.read(stockPurchaseRepositoryProvider);
    final purchase = await _run(() async {
      final pending = await storage.read(user.idPengguna);
      if (pending == null) {
        throw StateError('Tidak ada operasi pembelian tertunda.');
      }
      if (pending.endpoint != 'POST /pembelian-stok' ||
          pending.userId != user.idPengguna) {
        throw StateError(
          'Operasi pembelian tertunda tidak sesuai sesi pengguna.',
        );
      }
      return repository.createSnapshot(
        pending.payload,
        idempotencyKey: pending.key,
      );
    });
    await storage.clear(user.idPengguna);
    if (ref.mounted) {
      ref.invalidate(pendingPurchaseOperationProvider);
      _invalidate();
    }
    return purchase;
  }

  Future<void> discardPending() async {
    final user = ref.read(authControllerProvider).user;
    if (user != null) {
      final storage = ref.read(idempotencyStorageProvider);
      await storage.clear(user.idPengguna);
    }
    if (ref.mounted) {
      ref.invalidate(pendingPurchaseOperationProvider);
    }
  }

  Future<void> updatePurchase(
    int id, {
    required int supplierId,
    required String paymentMethod,
    required List<StockPurchaseDetailInput> details,
  }) async {
    await _run(
      () => ref
          .read(stockPurchaseRepositoryProvider)
          .update(
            id,
            supplierId: supplierId,
            paymentMethod: paymentMethod,
            details: details,
          ),
    );
    _invalidate(id);
  }

  Future<void> confirmPurchase(int id) async {
    await _run(() => ref.read(stockPurchaseRepositoryProvider).confirm(id));
    _invalidate(id);
  }

  Future<void> payPurchase(int id) async {
    await _run(() => ref.read(stockPurchaseRepositoryProvider).pay(id));
    _invalidate(id);
  }

  Future<void> uploadDocument(
    int id, {
    required String type,
    required String filePath,
  }) async {
    await _run(
      () => ref
          .read(stockPurchaseRepositoryProvider)
          .uploadDocument(id, type: type, filePath: filePath),
    );
    _invalidate(id);
  }

  Future<void> cancel(int id, {required String reason}) async {
    await _run(
      () =>
          ref.read(stockPurchaseRepositoryProvider).cancel(id, reason: reason),
    );
    _invalidate(id);
  }

  Future<ReceiptModel> receive(
    int id, {
    String? note,
    required List<ReceiptDetailInput> details,
  }) async {
    final receipt = await _run(
      () => ref
          .read(stockPurchaseRepositoryProvider)
          .receive(id, note: note, details: details),
    );
    _invalidate(id);
    return receipt;
  }

  void _invalidate([int? id]) {
    if (!ref.mounted) return;
    if (id != null) ref.invalidate(stockPurchaseDetailProvider(id));
    ref.invalidate(stockPurchaseListProvider);
    ref.invalidate(purchaseReceiptListProvider);
  }
}

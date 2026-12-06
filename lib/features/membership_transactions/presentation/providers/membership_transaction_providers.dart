import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/network/network_providers.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/membership_transactions/data/models/membership_transaction_models.dart';
import 'package:powergym_desktop/features/membership_transactions/data/repositories/membership_transaction_repository.dart';

final membershipTransactionRepositoryProvider =
    Provider<MembershipTransactionRepository>(
      (ref) => MembershipTransactionRepository(ref.watch(apiClientProvider)),
    );

class MembershipListFilter {
  const MembershipListFilter({this.page = 1, this.memberId, this.status});
  final int page;
  final int? memberId;
  final String? status;

  @override
  bool operator ==(Object other) =>
      other is MembershipListFilter &&
      other.page == page &&
      other.memberId == memberId &&
      other.status == status;

  @override
  int get hashCode => Object.hash(page, memberId, status);
}

class MembershipPaymentListFilter {
  const MembershipPaymentListFilter({
    this.page = 1,
    this.memberId,
    this.status,
    this.method,
    this.search,
    this.lifecycle = 'berjalan',
  });
  final int page;
  final int? memberId;
  final String? status;
  final String? method;
  final String? search;
  final String lifecycle;

  @override
  bool operator ==(Object other) =>
      other is MembershipPaymentListFilter &&
      other.page == page &&
      other.memberId == memberId &&
      other.status == status &&
      other.method == method &&
      other.search == search &&
      other.lifecycle == lifecycle;

  @override
  int get hashCode =>
      Object.hash(page, memberId, status, method, search, lifecycle);
}

final membershipListProvider = FutureProvider.autoDispose
    .family<PageResult<MembershipModel>, MembershipListFilter>((ref, filter) {
      return ref
          .watch(membershipTransactionRepositoryProvider)
          .memberships(
            page: filter.page,
            memberId: filter.memberId,
            status: filter.status,
          );
    });

final membershipDetailProvider = FutureProvider.autoDispose
    .family<MembershipModel, int>((ref, id) {
      return ref.watch(membershipTransactionRepositoryProvider).membership(id);
    });

final memberMembershipHistoryProvider = FutureProvider.autoDispose
    .family<PageResult<MembershipModel>, ({int memberId, int page})>(
      (ref, args) => ref
          .watch(membershipTransactionRepositoryProvider)
          .memberMemberships(args.memberId, page: args.page),
    );

final membershipPaymentListProvider = FutureProvider.autoDispose
    .family<PageResult<MembershipPaymentModel>, MembershipPaymentListFilter>((
      ref,
      filter,
    ) {
      return ref
          .watch(membershipTransactionRepositoryProvider)
          .payments(
            page: filter.page,
            memberId: filter.memberId,
            status: filter.status,
            method: filter.method,
            search: filter.search,
            lifecycle: filter.lifecycle,
          );
    });

final membershipPaymentDetailProvider = FutureProvider.autoDispose
    .family<MembershipPaymentModel, int>((ref, id) {
      return ref.watch(membershipTransactionRepositoryProvider).payment(id);
    });

final memberPaymentHistoryProvider = FutureProvider.autoDispose
    .family<PageResult<MembershipPaymentModel>, ({int memberId, int page})>(
      (ref, args) => ref
          .watch(membershipTransactionRepositoryProvider)
          .memberPayments(args.memberId, page: args.page),
    );

final cashierMembershipPackagesProvider = FutureProvider.autoDispose
    .family<PageResult<MembershipPackageModel>, ({int page, String search})>((
      ref,
      query,
    ) {
      return ref
          .watch(membershipTransactionRepositoryProvider)
          .cashierMembershipPackages(page: query.page, search: query.search);
    });

class MembershipTransactionMutationState {
  const MembershipTransactionMutationState({this.busy = false, this.error});
  final bool busy;
  final Object? error;
}

final membershipTransactionMutationProvider =
    NotifierProvider.autoDispose<
      MembershipTransactionMutationController,
      MembershipTransactionMutationState
    >(MembershipTransactionMutationController.new);

class MembershipTransactionMutationController
    extends Notifier<MembershipTransactionMutationState> {
  @override
  MembershipTransactionMutationState build() =>
      const MembershipTransactionMutationState();

  Future<T> _run<T>(Future<T> Function() action) async {
    if (state.busy) {
      throw StateError('Operasi transaksi membership sedang diproses.');
    }
    final keepAlive = ref.keepAlive();
    state = const MembershipTransactionMutationState(busy: true);
    try {
      final result = await action();
      if (ref.mounted) state = const MembershipTransactionMutationState();
      return result;
    } catch (error) {
      if (ref.mounted) state = MembershipTransactionMutationState(error: error);
      rethrow;
    } finally {
      keepAlive.close();
    }
  }

  Future<MembershipModel> createMembership({
    required int memberId,
    required int packageId,
  }) async {
    final result = await _run(
      () => ref
          .read(membershipTransactionRepositoryProvider)
          .createMembership(memberId: memberId, packageId: packageId),
    );
    if (ref.mounted) {
      ref.invalidate(membershipListProvider);
      ref.invalidate(memberMembershipHistoryProvider);
    }
    return result;
  }

  Future<MembershipPaymentModel> createPayment({
    required int membershipId,
    required String method,
  }) async {
    final result = await _run(
      () => ref
          .read(membershipTransactionRepositoryProvider)
          .createPayment(membershipId: membershipId, method: method),
    );
    if (ref.mounted) {
      ref.invalidate(membershipPaymentListProvider);
      ref.invalidate(memberPaymentHistoryProvider);
      ref.invalidate(membershipDetailProvider(membershipId));
      ref.invalidate(membershipListProvider);
    }
    return result;
  }

  Future<MembershipPaymentModel> uploadProof(
    int id, {
    required String filePath,
  }) async {
    final result = await _run(
      () => ref
          .read(membershipTransactionRepositoryProvider)
          .uploadProof(id, filePath: filePath),
    );
    _invalidatePayment(id, result.membershipId);
    return result;
  }

  Future<MembershipPaymentModel> confirmPayment(int id) async {
    final result = await _run(
      () =>
          ref.read(membershipTransactionRepositoryProvider).confirmPayment(id),
    );
    _invalidatePayment(id, result.membershipId);
    return result;
  }

  Future<MembershipPaymentModel> cancelPayment(int id) async {
    final result = await _run(
      () => ref.read(membershipTransactionRepositoryProvider).cancelPayment(id),
    );
    _invalidatePayment(id, result.membershipId);
    return result;
  }

  void _invalidatePayment(int paymentId, int membershipId) {
    if (!ref.mounted) return;
    ref.invalidate(membershipPaymentDetailProvider(paymentId));
    ref.invalidate(membershipPaymentListProvider);
    ref.invalidate(memberPaymentHistoryProvider);
    ref.invalidate(membershipDetailProvider(membershipId));
    ref.invalidate(membershipListProvider);
    ref.invalidate(memberMembershipHistoryProvider);
  }
}

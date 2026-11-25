import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/network/network_providers.dart';
import 'package:powergym_desktop/features/visits/data/models/visit_models.dart';
import 'package:powergym_desktop/features/visits/data/repositories/visit_repository.dart';

final visitRepositoryProvider = Provider<VisitRepository>(
  (ref) => VisitRepository(ref.watch(apiClientProvider)),
);

class VisitQuery {
  const VisitQuery({this.page = 1, this.status, this.method, this.search});
  final int page;
  final String? status, method;
  final String? search;
  @override
  bool operator ==(Object other) =>
      other is VisitQuery &&
      other.page == page &&
      other.status == status &&
      other.method == method &&
      other.search == search;
  @override
  int get hashCode => Object.hash(page, status, method, search);
}

final visitsProvider = FutureProvider.autoDispose
    .family<VisitListResult, VisitQuery>(
      (ref, query) => ref
          .read(visitRepositoryProvider)
          .visits(
            page: query.page,
            status: query.status,
            method: query.method,
            search: query.search,
          ),
    );

enum VisitMutationStatus { idle, loading, success, error }

class VisitMutationState {
  const VisitMutationState({
    this.status = VisitMutationStatus.idle,
    this.error,
    this.result,
  });

  final VisitMutationStatus status;
  final Object? error;
  final VisitModel? result;

  bool get busy => status == VisitMutationStatus.loading;
}

final visitMutationProvider =
    NotifierProvider.autoDispose<VisitMutationController, VisitMutationState>(
      VisitMutationController.new,
    );

class VisitMutationController extends Notifier<VisitMutationState> {
  @override
  VisitMutationState build() => const VisitMutationState();

  Future<VisitModel?> run(Future<VisitModel> Function() action) async {
    if (state.busy) return null;
    state = const VisitMutationState(status: VisitMutationStatus.loading);
    try {
      final result = await action();
      if (ref.mounted) {
        state = VisitMutationState(
          status: VisitMutationStatus.success,
          result: result,
        );
      }
      return result;
    } catch (error) {
      if (ref.mounted) {
        state = VisitMutationState(
          status: VisitMutationStatus.error,
          error: error,
        );
      }
      return null;
    }
  }

  Future<VisitModel?> uploadProof(int id, {required String filePath}) => run(
    () => ref.read(visitRepositoryProvider).uploadProof(id, filePath: filePath),
  );
}

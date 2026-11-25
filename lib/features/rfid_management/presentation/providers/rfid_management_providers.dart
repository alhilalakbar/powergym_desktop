import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/network/network_providers.dart';
import 'package:powergym_desktop/features/rfid_management/data/models/rfid_management_models.dart';
import 'package:powergym_desktop/features/rfid_management/data/repositories/rfid_management_repository.dart';

final rfidManagementRepositoryProvider = Provider<RfidManagementRepository>(
  (ref) => RfidManagementRepository(ref.watch(apiClientProvider)),
);

final rfidCardsProvider = FutureProvider.autoDispose
    .family<RfidCardListResult, ({int memberId, int page})>(
      (ref, args) => ref
          .read(rfidManagementRepositoryProvider)
          .cards(args.memberId, page: args.page),
    );

class RfidMutationState {
  const RfidMutationState({this.busy = false, this.error, this.success});
  final bool busy;
  final Object? error;
  final String? success;
}

final rfidMutationProvider =
    NotifierProvider.autoDispose<RfidMutationController, RfidMutationState>(
      RfidMutationController.new,
    );

class RfidMutationController extends Notifier<RfidMutationState> {
  @override
  RfidMutationState build() => const RfidMutationState();

  Future<RfidCardModel?> save({
    required int memberId,
    required String uid,
  }) async {
    if (state.busy) return null;
    final value = uid.trim();
    if (value.isEmpty) {
      state = const RfidMutationState(
        error: FormatException('UID RFID wajib diisi.'),
      );
      return null;
    }
    state = const RfidMutationState(busy: true);
    try {
      final card = await ref
          .read(rfidManagementRepositoryProvider)
          .registerOrReplace(memberId, value);
      if (ref.mounted) {
        ref.invalidate(rfidCardsProvider((memberId: memberId, page: 1)));
        state = const RfidMutationState(
          success: 'Kartu RFID berhasil disimpan.',
        );
      }
      return card;
    } catch (error) {
      if (ref.mounted) state = RfidMutationState(error: error);
      return null;
    }
  }
}

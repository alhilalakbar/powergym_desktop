import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/network/network_providers.dart';
import 'package:powergym_desktop/shared/models/pagination.dart';
import 'package:powergym_desktop/features/member_checkin/data/models/member_checkin_models.dart';
import 'package:powergym_desktop/features/member_checkin/data/repositories/member_checkin_repository.dart';

final memberCheckinRepositoryProvider = Provider<MemberCheckinRepository>(
  (ref) => MemberCheckinRepository(ref.watch(apiClientProvider)),
);

class MemberCheckinHistoryQuery {
  const MemberCheckinHistoryQuery({
    this.page = 1,
    this.memberId,
    this.uid,
    this.dateFrom,
    this.dateTo,
  });
  final int page;
  final int? memberId;
  final String? uid, dateFrom, dateTo;
  @override
  bool operator ==(Object other) =>
      other is MemberCheckinHistoryQuery &&
      other.page == page &&
      other.memberId == memberId &&
      other.uid == uid &&
      other.dateFrom == dateFrom &&
      other.dateTo == dateTo;
  @override
  int get hashCode => Object.hash(page, memberId, uid, dateFrom, dateTo);
}

final memberCheckinHistoryProvider = FutureProvider.autoDispose
    .family<PageResult<MemberCheckinHistoryModel>, MemberCheckinHistoryQuery>(
      (ref, query) => ref
          .read(memberCheckinRepositoryProvider)
          .history(
            page: query.page,
            memberId: query.memberId,
            uid: query.uid,
            dateFrom: query.dateFrom,
            dateTo: query.dateTo,
          ),
    );

class MemberCheckinState {
  const MemberCheckinState({
    this.uid = '',
    this.preview,
    this.result,
    this.error,
    this.previewBusy = false,
    this.checkinBusy = false,
  });

  final String uid;
  final MemberCheckinPreviewModel? preview;
  final MemberCheckinModel? result;
  final Object? error;
  final bool previewBusy, checkinBusy;

  bool get canCheckin =>
      previewBusy == false &&
      checkinBusy == false &&
      preview?.eligible == true &&
      preview?.card.uid == uid;

  MemberCheckinState copyWith({
    String? uid,
    MemberCheckinPreviewModel? preview,
    MemberCheckinModel? result,
    Object? error = _unset,
    bool? previewBusy,
    bool? checkinBusy,
    bool clearPreview = false,
    bool clearResult = false,
  }) => MemberCheckinState(
    uid: uid ?? this.uid,
    preview: clearPreview ? null : (preview ?? this.preview),
    result: clearResult ? null : (result ?? this.result),
    error: identical(error, _unset) ? this.error : error,
    previewBusy: previewBusy ?? this.previewBusy,
    checkinBusy: checkinBusy ?? this.checkinBusy,
  );
}

const _unset = Object();

final memberCheckinProvider =
    NotifierProvider.autoDispose<MemberCheckinController, MemberCheckinState>(
      MemberCheckinController.new,
    );

class MemberCheckinController extends Notifier<MemberCheckinState> {
  @override
  MemberCheckinState build() => const MemberCheckinState();
  void prepareForNextScan() {
    state = state.copyWith(uid: '', clearPreview: true, error: null);
  }

  void setUid(String value) {
    final uid = value.trim();
    if (uid == state.uid) return;
    state = state.copyWith(
      uid: uid,
      clearPreview: true,
      clearResult: true,
      error: null,
    );
  }

  Future<void> preview() async {
    final uid = state.uid.trim();
    if (uid.isEmpty) {
      state = state.copyWith(
        error: const ValidationException(message: 'UID RFID wajib diisi.'),
        clearPreview: true,
        clearResult: true,
      );
      return;
    }
    if (state.previewBusy || state.checkinBusy) return;
    state = state.copyWith(previewBusy: true, error: null, clearResult: true);
    try {
      final result = await ref
          .read(memberCheckinRepositoryProvider)
          .preview(uid);
      if (ref.mounted && state.uid == uid) {
        state = state.copyWith(preview: result, previewBusy: false);
        await checkin();
      }
    } catch (error) {
      if (ref.mounted) {
        state = state.copyWith(
          uid: '',
          previewBusy: false,
          error: error,
          clearPreview: true,
        );
      }
    }
  }

  Future<void> checkin() async {
    final uid = state.uid.trim();
    if (!state.canCheckin || uid.isEmpty) return;
    state = state.copyWith(checkinBusy: true, error: null);
    try {
      final result = await ref
          .read(memberCheckinRepositoryProvider)
          .checkin(uid);
      if (ref.mounted && state.uid == uid) {
        state = state.copyWith(checkinBusy: false, result: result);
      }
    } catch (error) {
      if (ref.mounted) {
        state = state.copyWith(
          uid: '',
          checkinBusy: false,
          error: error,
          clearPreview: true,
        );
      }
    }
  }
}

String? checkinReason(Object? error) {
  if (error is! AppException || error.errors is! Map) return null;
  return (error.errors as Map)['reason']?.toString();
}

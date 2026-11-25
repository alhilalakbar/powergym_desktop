import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/shared/models/pagination.dart';
import 'package:powergym_desktop/features/member_checkin/data/models/member_checkin_models.dart';

class MemberCheckinRepository {
  MemberCheckinRepository(this.api);

  final ApiClient api;

  Future<MemberCheckinPreviewModel> preview(String uid) async {
    final response = await api.get<Object?>(
      'member-checkins/preview',
      queryParameters: {'uuid_kartu': uid},
    );
    return MemberCheckinPreviewModel.fromJson(response.data);
  }

  Future<MemberCheckinModel> checkin(String uid) async {
    final response = await api.post<Object?>(
      'member-checkins',
      data: {'uuid_kartu': uid},
    );
    return MemberCheckinModel.fromJson(response.data);
  }

  Future<PageResult<MemberCheckinHistoryModel>> history({
    int page = 1,
    int? memberId,
    String? uid,
    String? dateFrom,
    String? dateTo,
  }) async {
    final response = await api.get<List<Object?>>(
      'member-checkins',
      queryParameters: {
        'page': page,
        'per_page': 20,
        if (memberId != null) 'id_member': memberId,
        if (uid?.trim().isNotEmpty ?? false) 'uuid_kartu': uid!.trim(),
        if (dateFrom != null) 'date_from': dateFrom,
        if (dateTo != null) 'date_to': dateTo,
      },
      decoder: (data) => (data as List).toList(),
    );
    return PageResult(
      (response.data ?? const [])
          .map(MemberCheckinHistoryModel.fromJson)
          .toList(),
      PaginationMeta.fromJson(response.meta),
    );
  }

  Future<PageResult<MemberCheckinHistoryModel>> memberHistory(
    int memberId, {
    int page = 1,
  }) async {
    final response = await api.get<List<Object?>>(
      'members/$memberId/checkins',
      queryParameters: {'page': page, 'per_page': 20},
      decoder: (data) => (data as List).toList(),
    );
    return PageResult(
      (response.data ?? const [])
          .map(MemberCheckinHistoryModel.fromJson)
          .toList(),
      PaginationMeta.fromJson(response.meta),
    );
  }
}

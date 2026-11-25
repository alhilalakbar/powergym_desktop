import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/features/member_status/data/models/member_status_models.dart';

class MemberStatusRepository {
  const MemberStatusRepository(this.api);
  final ApiClient api;

  Future<MemberStatusModel> find({String? uid, String? code, int? id}) async {
    final response = await api.get<Object?>(
      'member-status',
      queryParameters: {
        ...?uid == null ? null : {'uuid_kartu': uid},
        ...?code == null ? null : {'kode_member': code},
        ...?id == null ? null : {'id_member': id},
      },
    );
    return MemberStatusModel.fromJson(response.data);
  }
}

import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/shared/models/pagination.dart';
import 'package:powergym_desktop/features/rfid_management/data/models/rfid_management_models.dart';

class RfidManagementRepository {
  RfidManagementRepository(this.api);
  final ApiClient api;

  Future<RfidCardListResult> cards(int memberId, {int page = 1}) async {
    final response = await api.get<List<Object?>>(
      'members/$memberId/rfid-cards',
      queryParameters: {'page': page, 'per_page': 20},
      decoder: (data) => (data as List).toList(),
    );
    return RfidCardListResult(
      (response.data ?? const []).map(RfidCardModel.fromJson).toList(),
      PaginationMeta.fromJson(response.meta),
    );
  }

  Future<RfidCardModel> card(int id) async {
    final response = await api.get<Object?>('rfid-cards/$id');
    return RfidCardModel.fromJson(response.data);
  }

  Future<RfidCardModel> registerOrReplace(int memberId, String uid) async {
    final response = await api.post<Object?>(
      'members/$memberId/rfid-cards',
      data: {'uuid_kartu': uid},
    );
    final data = (response.data as Map?)?.cast<String, dynamic>();
    return RfidCardModel.fromJson(data?['card']);
  }
}

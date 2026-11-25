import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/purchasing/requests/data/models/purchase_request_models.dart';

class PurchaseRequestRepository {
  PurchaseRequestRepository(this.api);
  final ApiClient api;
  Future<PageResult<PurchaseRequestModel>> list({
    int page = 1,
    String? status,
    String? search,
    bool availableForPurchase = false,
    String? lifecycle,
  }) async {
    final queryParameters = <String, dynamic>{'page': page, 'per_page': 20};
    if (status != null) queryParameters['status_permintaan'] = status;
    if (search?.trim().isNotEmpty ?? false) {
      queryParameters['search'] = search!.trim();
    }
    if (availableForPurchase) queryParameters['tersedia_untuk_pembelian'] = 1;
    if (lifecycle != null) queryParameters['lifecycle'] = lifecycle;
    final r = await api.get<List<Object?>>(
      'permintaan-pembelian',
      queryParameters: queryParameters,
      decoder: (d) => (d as List).toList(),
    );
    return PageResult(
      (r.data ?? const []).map(PurchaseRequestModel.fromJson).toList(),
      PaginationMeta.fromJson(r.meta),
    );
  }

  Future<PurchaseRequestModel> detail(int id) async {
    final r = await api.get<Object?>('permintaan-pembelian/$id');
    return PurchaseRequestModel.fromJson(r.data);
  }

  Future<BinaryResponse> document(int id, String type) =>
      api.getBinary('permintaan-pembelian/$id/documents/$type');

  Future<PurchaseRequestModel> create({
    String? reason,
    String? note,
    required List<Map<String, dynamic>> details,
  }) => _save('permintaan-pembelian', {
    'alasan': reason,
    'catatan': note,
    'details': details,
  });
  Future<PurchaseRequestModel> update(
    int id, {
    String? reason,
    String? note,
    required List<Map<String, dynamic>> details,
  }) => _save('permintaan-pembelian/$id', {
    'alasan': reason,
    'catatan': note,
    'details': details,
  }, put: true);
  Future<PurchaseRequestModel> decide(
    int id, {
    required String status,
    String? note,
    required List<Map<String, dynamic>> details,
  }) => _save('permintaan-pembelian/$id/keputusan', {
    'status': status,
    'catatan': note,
    'details': details,
  });
  Future<PurchaseRequestModel> _save(
    String path,
    Map<String, dynamic> data, {
    bool put = false,
  }) async {
    final r = put
        ? await api.put<Object?>(path, data: data)
        : await api.post<Object?>(path, data: data);
    return PurchaseRequestModel.fromJson(r.data);
  }
}

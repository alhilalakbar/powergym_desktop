import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/opening_stock/data/models/opening_stock_models.dart';

class OpeningStockRepository {
  OpeningStockRepository(this.api);
  final ApiClient api;

  Future<PageResult<OpeningStockModel>> list({
    int page = 1,
    String? search,
  }) async {
    final response = await api.get<List<Object?>>(
      'stok-awal',
      queryParameters: {
        'page': page,
        'per_page': 20,
        if (search?.trim().isNotEmpty ?? false) 'search': search,
      },
      decoder: (data) => (data as List).toList(),
    );
    return PageResult(
      (response.data ?? const []).map(OpeningStockModel.fromJson).toList(),
      PaginationMeta.fromJson(response.meta),
    );
  }

  Future<OpeningStockModel> detail(int id) async {
    final response = await api.get<Object?>('stok-awal/$id');
    return OpeningStockModel.fromJson(response.data);
  }

  Future<OpeningStockModel> create({
    String? note,
    required List<Map<String, dynamic>> details,
  }) => _save('stok-awal', {'catatan': note, 'details': details});
  Future<OpeningStockModel> update(
    int id, {
    String? note,
    required List<Map<String, dynamic>> details,
  }) =>
      _save('stok-awal/$id', {'catatan': note, 'details': details}, put: true);
  Future<OpeningStockModel> post(int id) async {
    final response = await api.post<Object?>('stok-awal/$id/post');
    return OpeningStockModel.fromJson(response.data);
  }

  Future<void> delete(int id) =>
      api.delete<Object?>('stok-awal/$id').then((_) {});

  Future<OpeningStockModel> _save(
    String path,
    Map<String, dynamic> data, {
    bool put = false,
  }) async {
    final response = put
        ? await api.put<Object?>(path, data: data)
        : await api.post<Object?>(path, data: data);
    return OpeningStockModel.fromJson(response.data);
  }
}

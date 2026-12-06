import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/sales/data/models/sales_models.dart';

class SalesRepository {
  SalesRepository(this.api);
  final ApiClient api;

  Future<PageResult<SaleModel>> sales({
    int page = 1,
    String? status,
    String? method,
    String? search,
  }) async {
    final response = await api.get<List<Object?>>(
      'sales',
      queryParameters: {
        'page': page,
        'per_page': 20,
        ...?status == null ? null : {'status_pembayaran': status},
        ...?method == null ? null : {'metode_pembayaran': method},
        ...?search == null ? null : {'search': search},
      },
      decoder: (data) => (data as List).toList(),
    );
    return PageResult(
      (response.data ?? const []).map(SaleModel.fromJson).toList(),
      PaginationMeta.fromJson(response.meta),
    );
  }

  Future<SaleModel> sale(int id) async {
    final response = await api.get<Object?>('sales/$id');
    return SaleModel.fromJson(response.data);
  }

  Future<SaleModel> createSale({
    required String method,
    required List<Map<String, int>> details,
  }) async {
    final response = await api.post<Object?>(
      'sales',
      data: {'metode_pembayaran': method, 'details': details},
    );
    return SaleModel.fromJson(response.data);
  }

  Future<SaleModel> uploadProof(int id, {required String filePath}) async {
    final response = await api.postMultipart<Object?>(
      'sales/$id/proof',
      field: 'bukti_pembayaran',
      filePath: filePath,
    );
    return SaleModel.fromJson(response.data);
  }

  Future<BinaryResponse> paymentProof(int id) =>
      api.getBinary('reports/payment-proofs/sales/$id');

  Future<SaleModel> confirmSale(int id) async {
    final response = await api.post<Object?>('sales/$id/confirm');
    return SaleModel.fromJson(response.data);
  }

  Future<SaleModel> cancelSale(int id) async {
    final response = await api.post<Object?>('sales/$id/cancel');
    return SaleModel.fromJson(response.data);
  }
}

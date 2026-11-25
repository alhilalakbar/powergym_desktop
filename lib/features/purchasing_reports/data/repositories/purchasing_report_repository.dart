import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/purchasing_reports/data/models/purchasing_report_models.dart';

class PurchasingReportRepository {
  PurchasingReportRepository(this.api);
  final ApiClient api;

  Future<PageResult<PurchasingReportModel>> list({
    int page = 1,
    String? dateFrom,
    String? dateTo,
    String? search,
    String? receiptStatus,
    String? paymentStatus,
    String? purchaseStatus,
    int? supplierId,
    int? requestId,
  }) async {
    final response = await api.get<List<Object?>>(
      'reports/purchases',
      queryParameters: {
        'page': page,
        'per_page': 20,
        ...?dateFrom == null ? null : {'date_from': dateFrom},
        ...?dateTo == null ? null : {'date_to': dateTo},
        ...?search == null ? null : {'search': search},
        ...?receiptStatus == null ? null : {'status_penerimaan': receiptStatus},
        ...?paymentStatus == null ? null : {'status_pembayaran': paymentStatus},
        ...?purchaseStatus == null
            ? null
            : {'status_pembelian': purchaseStatus},
        ...?supplierId == null ? null : {'id_supplier_produk': supplierId},
        ...?requestId == null ? null : {'id_permintaan': requestId},
      },
      decoder: (data) => (data as List).toList(),
    );
    return PageResult(
      (response.data ?? const []).map(PurchasingReportModel.fromJson).toList(),
      PaginationMeta.fromJson(response.meta),
    );
  }

  Future<PurchasingReportModel> detail(int id) async {
    final response = await api.get<Object?>('reports/purchases/$id');
    return PurchasingReportModel.fromJson(response.data);
  }

  Future<BinaryResponse> document(int id, String type) =>
      api.getBinary('pembelian-stok/$id/documents/$type');

  Future<BinaryResponse> export({
    required String format,
    String? dateFrom,
    String? dateTo,
    String? search,
    String? receiptStatus,
    String? paymentStatus,
    String? purchaseStatus,
    int? supplierId,
  }) => api.getBinary(
    'reports/purchases/export/$format?${Uri(queryParameters: {
      ...?dateFrom == null ? null : {'date_from': dateFrom},
      ...?dateTo == null ? null : {'date_to': dateTo},
      ...?search == null || search.isEmpty ? null : {'search': search},
      ...?receiptStatus == null ? null : {'status_penerimaan': receiptStatus},
      ...?paymentStatus == null ? null : {'status_pembayaran': paymentStatus},
      ...?purchaseStatus == null ? null : {'status_pembelian': purchaseStatus},
      ...?supplierId == null ? null : {'id_supplier_produk': '$supplierId'},
    }).query}',
  );
}

// ignore_for_file: use_null_aware_elements

import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/shared/models/pagination.dart';
import 'package:powergym_desktop/features/visits/data/models/visit_models.dart';

class VisitRepository {
  VisitRepository(this.api);
  final ApiClient api;
  Future<VisitListResult> visits({
    int page = 1,
    String? status,
    String? method,
    String? search,
  }) async {
    final response = await api.get<List<Object?>>(
      'visits',
      queryParameters: {
        'page': page,
        'per_page': 20,
        if (status != null) 'status_pembayaran': status,
        if (method != null) 'metode_pembayaran': method,
        if (search != null) 'search': search,
      },
      decoder: (data) => (data as List).toList(),
    );
    return VisitListResult(
      (response.data ?? const []).map(VisitModel.fromJson).toList(),
      PaginationMeta.fromJson(response.meta),
    );
  }

  Future<VisitModel> visit(int id) async {
    final response = await api.get<Object?>('visits/$id');
    return VisitModel.fromJson(response.data);
  }

  Future<BinaryResponse> paymentProof(int id) =>
      api.getBinary('reports/payment-proofs/visits/$id');

  Future<VisitModel> uploadProof(int id, {required String filePath}) async {
    final response = await api.postMultipart<Object?>(
      'visits/$id/proof',
      field: 'bukti_pembayaran',
      filePath: filePath,
    );
    return VisitModel.fromJson(response.data);
  }

  Future<VisitModel> create(String method) async {
    final response = await api.post<Object?>(
      'visits',
      data: {'metode_pembayaran': method},
    );
    return VisitModel.fromJson(response.data);
  }

  Future<VisitModel> confirm(int id) async {
    final response = await api.post<Object?>('visits/$id/confirm');
    return VisitModel.fromJson(response.data);
  }

  Future<VisitModel> cancel(int id) async {
    final response = await api.post<Object?>('visits/$id/cancel');
    return VisitModel.fromJson(response.data);
  }
}

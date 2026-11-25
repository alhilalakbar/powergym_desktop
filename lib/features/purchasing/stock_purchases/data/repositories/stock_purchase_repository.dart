import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/purchasing/stock_purchases/data/models/stock_purchase_models.dart';
import 'package:powergym_desktop/shared/models/pagination.dart';

class StockPurchaseRepository {
  StockPurchaseRepository(this.api);
  final ApiClient api;

  Future<PageResult<StockPurchaseModel>> list({
    int page = 1,
    String lifecycle = 'berjalan',
    String? receiptStatus,
    String? purchaseStatus,
    String? paymentStatus,
    int? supplierId,
    int? requestId,
    String? search,
  }) async {
    final response = await api.get<List<Object?>>(
      'pembelian-stok',
      queryParameters: {
        'page': page,
        'per_page': 20,
        'lifecycle': lifecycle,
        ...?receiptStatus == null ? null : {'status_penerimaan': receiptStatus},
        ...?purchaseStatus == null
            ? null
            : {'status_pembelian': purchaseStatus},
        ...?paymentStatus == null ? null : {'status_pembayaran': paymentStatus},
        ...?supplierId == null ? null : {'id_supplier_produk': supplierId},
        ...?requestId == null ? null : {'id_permintaan': requestId},
        if (search?.trim().isNotEmpty ?? false) 'search': search!.trim(),
      },
      decoder: (data) => (data as List).toList(),
    );
    return PageResult(
      (response.data ?? const []).map(StockPurchaseModel.fromJson).toList(),
      PaginationMeta.fromJson(response.meta),
    );
  }

  Future<StockPurchaseModel> detail(int id) async {
    final response = await api.get<Object?>('pembelian-stok/$id');
    return StockPurchaseModel.fromJson(response.data);
  }

  Future<StockPurchaseModel> create({
    required int requestId,
    required int supplierId,
    required String paymentMethod,
    required List<StockPurchaseDetailInput> details,
    required String idempotencyKey,
  }) => createSnapshot({
    'id_permintaan': requestId,
    'id_supplier_produk': supplierId,
    'metode_pembayaran': paymentMethod,
    'details': details.map((detail) => detail.toJson()).toList(),
  }, idempotencyKey: idempotencyKey);

  Future<StockPurchaseModel> createSnapshot(
    Map<String, dynamic> payload, {
    required String idempotencyKey,
  }) => _save(
    'pembelian-stok',
    payload,
    headers: {'Idempotency-Key': idempotencyKey},
  );

  Future<StockPurchaseModel> update(
    int id, {
    required int supplierId,
    required String paymentMethod,
    required List<StockPurchaseDetailInput> details,
  }) => _save('pembelian-stok/$id', {
    'id_supplier_produk': supplierId,
    'metode_pembayaran': paymentMethod,
    'details': details.map((detail) => detail.toJson()).toList(),
  }, put: true);

  Future<StockPurchaseModel> cancel(int id, {required String reason}) async {
    final response = await api.post<Object?>(
      'pembelian-stok/$id/cancel',
      data: {'alasan_pembatalan': reason},
    );
    return StockPurchaseModel.fromJson(response.data);
  }

  Future<StockPurchaseModel> confirm(int id) async {
    final response = await api.post<Object?>('pembelian-stok/$id/confirm');
    return StockPurchaseModel.fromJson(response.data);
  }

  Future<StockPurchaseModel> pay(int id, {String? filePath}) async {
    final response = filePath == null
        ? await api.post<Object?>('pembelian-stok/$id/pay')
        : await api.postMultipart<Object?>(
            'pembelian-stok/$id/pay',
            field: 'bukti_pembayaran',
            filePath: filePath,
          );
    return StockPurchaseModel.fromJson(response.data);
  }

  Future<StockPurchaseModel> uploadDocument(
    int id, {
    required String type,
    required String filePath,
  }) async {
    final response = await api.postMultipart<Object?>(
      'pembelian-stok/$id/documents/$type',
      field: 'document',
      filePath: filePath,
    );
    return StockPurchaseModel.fromJson(response.data);
  }

  Future<BinaryResponse> downloadDocument(int id, {required String type}) =>
      api.getBinary('pembelian-stok/$id/documents/$type');

  Future<ReceiptModel> receive(
    int id, {
    String? note,
    required List<ReceiptDetailInput> details,
  }) async {
    final response = await api.post<Object?>(
      'pembelian-stok/$id/penerimaan',
      data: {
        ...?note == null ? null : {'catatan': note},
        'details': details.map((detail) => detail.toJson()).toList(),
      },
    );
    return ReceiptModel.fromJson(response.data);
  }

  Future<PageResult<ReceiptModel>> receipts({
    int page = 1,
    String? search,
  }) async {
    final response = await api.get<List<Object?>>(
      'penerimaan-pembelian',
      queryParameters: {
        'page': page,
        'per_page': 20,
        if (search?.trim().isNotEmpty ?? false) 'search': search!.trim(),
      },
      decoder: (data) => (data as List).toList(),
    );
    return PageResult(
      (response.data ?? const []).map(ReceiptModel.fromJson).toList(),
      PaginationMeta.fromJson(response.meta),
    );
  }

  Future<StockPurchaseModel> _save(
    String path,
    Map<String, dynamic> data, {
    bool put = false,
    Map<String, dynamic>? headers,
  }) async {
    final response = put
        ? await api.put<Object?>(path, data: data)
        : await api.post<Object?>(path, data: data, headers: headers);
    return StockPurchaseModel.fromJson(response.data);
  }
}

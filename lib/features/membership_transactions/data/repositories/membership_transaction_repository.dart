import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/features/membership_transactions/data/models/membership_transaction_models.dart';

class MembershipTransactionRepository {
  MembershipTransactionRepository(this.api);

  final ApiClient api;

  Future<RfidMemberResolution> resolveMemberByRfid(String uid) async {
    final response = await api.get<Object?>(
      'rfid-cards/resolve',
      queryParameters: {'uuid_kartu': uid},
    );
    return RfidMemberResolution.fromJson(response.data);
  }

  Future<PageResult<MembershipModel>> memberships({
    int page = 1,
    int? memberId,
    String? status,
  }) async {
    final response = await api.get<List<Object?>>(
      'memberships',
      queryParameters: {
        'page': page,
        'per_page': 20,
        ...?memberId == null ? null : {'id_member': memberId},
        ...?status == null ? null : {'status_membership': status},
      },
      decoder: (data) => (data as List).toList(),
    );
    return PageResult(
      (response.data ?? const []).map(MembershipModel.fromJson).toList(),
      PaginationMeta.fromJson(response.meta),
    );
  }

  Future<MembershipModel> membership(int id) async {
    final response = await api.get<Object?>('memberships/$id');
    return MembershipModel.fromJson(response.data);
  }

  Future<PageResult<MembershipModel>> memberMemberships(
    int memberId, {
    int page = 1,
  }) => _membershipPage('members/$memberId/memberships', page);

  Future<MembershipModel> createMembership({
    required int memberId,
    required int packageId,
  }) async {
    final response = await api.post<Object?>(
      'memberships',
      data: {'id_member': memberId, 'id_paket_membership': packageId},
    );
    return MembershipModel.fromJson(response.data);
  }

  Future<PageResult<MembershipPaymentModel>> payments({
    int page = 1,
    int? memberId,
    String? status,
    String? method,
    String? search,
    String lifecycle = 'berjalan',
  }) async {
    final response = await api.get<List<Object?>>(
      'payments',
      queryParameters: {
        'page': page,
        'per_page': 20,
        'lifecycle': lifecycle,
        ...?memberId == null ? null : {'id_member': memberId},
        ...?status == null ? null : {'status_pembayaran': status},
        ...?method == null ? null : {'metode_pembayaran': method},
        if (search?.trim().isNotEmpty ?? false) 'search': search!.trim(),
      },
      decoder: (data) => (data as List).toList(),
    );
    return PageResult(
      (response.data ?? const []).map(MembershipPaymentModel.fromJson).toList(),
      PaginationMeta.fromJson(response.meta),
    );
  }

  Future<MembershipPaymentModel> payment(int id) async {
    final response = await api.get<Object?>('payments/$id');
    return MembershipPaymentModel.fromJson(response.data);
  }

  Future<PageResult<MembershipPaymentModel>> memberPayments(
    int memberId, {
    int page = 1,
  }) => _paymentPage('members/$memberId/payments', page);

  Future<MembershipPaymentModel> createPayment({
    required int membershipId,
    required String method,
  }) async {
    final response = await api.post<Object?>(
      'payments',
      data: {'id_membership': membershipId, 'metode_pembayaran': method},
    );
    return MembershipPaymentModel.fromJson(response.data);
  }

  Future<MembershipPaymentModel> uploadProof(
    int id, {
    required String filePath,
  }) async {
    final response = await api.postMultipart<Object?>(
      'payments/$id/proof',
      field: 'bukti_pembayaran',
      filePath: filePath,
    );
    return MembershipPaymentModel.fromJson(response.data);
  }

  Future<BinaryResponse> paymentProof(int id) =>
      api.getBinary('reports/payment-proofs/membership/$id');

  Future<MembershipPaymentModel> confirmPayment(int id) async {
    final response = await api.post<Object?>('payments/$id/confirm');
    return MembershipPaymentModel.fromJson(response.data);
  }

  Future<MembershipPaymentModel> cancelPayment(int id) async {
    final response = await api.post<Object?>('payments/$id/cancel');
    return MembershipPaymentModel.fromJson(response.data);
  }

  Future<PageResult<MembershipPackageModel>> cashierMembershipPackages({
    int page = 1,
    String? search,
  }) async {
    final response = await api.get<List<Object?>>(
      'cashier/membership-packages',
      queryParameters: {
        'page': page,
        'per_page': 20,
        if (search?.trim().isNotEmpty ?? false) 'search': search!.trim(),
      },
      decoder: (data) => (data as List).toList(),
    );
    return PageResult(
      (response.data ?? const []).map(MembershipPackageModel.fromJson).toList(),
      PaginationMeta.fromJson(response.meta),
    );
  }

  Future<PageResult<MembershipModel>> _membershipPage(
    String path,
    int page,
  ) async {
    final response = await api.get<List<Object?>>(
      path,
      queryParameters: {'page': page, 'per_page': 20},
      decoder: (data) => (data as List).toList(),
    );
    return PageResult(
      (response.data ?? const []).map(MembershipModel.fromJson).toList(),
      PaginationMeta.fromJson(response.meta),
    );
  }

  Future<PageResult<MembershipPaymentModel>> _paymentPage(
    String path,
    int page,
  ) async {
    final response = await api.get<List<Object?>>(
      path,
      queryParameters: {'page': page, 'per_page': 20},
      decoder: (data) => (data as List).toList(),
    );
    return PageResult(
      (response.data ?? const []).map(MembershipPaymentModel.fromJson).toList(),
      PaginationMeta.fromJson(response.meta),
    );
  }
}

import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';

class MasterDataRepository {
  MasterDataRepository(this._api);
  final ApiClient _api;

  Future<PageResult<CategoryModel>> categories({
    int page = 1,
    String? search,
    String status = 'aktif',
  }) => _list(
    'kategori-produk',
    page,
    search,
    CategoryModel.fromJson,
    extra: {'status_kategori': status},
  );
  Future<PageResult<ProductModel>> products({
    int page = 1,
    String? search,
    int? categoryId,
    String status = 'aktif',
    bool lowStockOnly = false,
  }) => _list(
    'produk',
    page,
    search,
    ProductModel.fromJson,
    extra: {
      'id_kategori_produk': categoryId,
      'status_produk': status,
      if (lowStockOnly) 'low_stock_only': true,
    },
  );

  Future<PageResult<ProductModel>> cashierProducts({
    int page = 1,
    String? search,
  }) => _list('cashier/products', page, search, ProductModel.fromJson);
  Future<PageResult<SupplierModel>> suppliers({
    int page = 1,
    String? search,
    String status = 'aktif',
  }) => _list(
    'supplier',
    page,
    search,
    SupplierModel.fromJson,
    extra: {'status_supplier': status},
  );
  Future<PageResult<MembershipPackageModel>> membershipPackages({
    int page = 1,
    String? search,
    String status = 'aktif',
  }) => _list(
    'paket-membership',
    page,
    search,
    MembershipPackageModel.fromJson,
    extra: {'status_paket': status},
  );
  Future<MembershipPackageModel> membershipPackage(int id) =>
      _get('paket-membership/$id', MembershipPackageModel.fromJson);
  Future<MembershipPackageModel> createMembershipPackage(
    Map<String, dynamic> data,
  ) => _save('paket-membership', data, MembershipPackageModel.fromJson);
  Future<MembershipPackageModel> updateMembershipPackage(
    int id,
    Map<String, dynamic> data,
  ) => _save(
    'paket-membership/$id',
    data,
    MembershipPackageModel.fromJson,
    put: true,
  );
  Future<PageResult<MemberModel>> members({
    int page = 1,
    String? search,
    String status = 'aktif',
  }) => _list(
    'members',
    page,
    search,
    MemberModel.fromJson,
    extra: {'status_member': status},
  );
  Future<MemberModel> member(int id) =>
      _get('members/$id', MemberModel.fromJson);
  Future<MemberModel> createMember(Map<String, dynamic> data) =>
      _save('members', data, MemberModel.fromJson);
  Future<MemberModel> updateMember(int id, Map<String, dynamic> data) =>
      _save('members/$id', data, MemberModel.fromJson, put: true);
  Future<void> deactivate(String type, int id) =>
      _action('$type/$id/deactivate');
  Future<void> deactivateMember(int id) => _action('members/$id/deactivate');
  Future<void> deactivateCategory(int id) =>
      _action('kategori-produk/$id/deactivate');
  Future<void> deactivateProduct(int id) => _action('produk/$id/deactivate');
  Future<void> deactivateSupplier(int id) => _action('supplier/$id/deactivate');
  Future<void> deactivatePackage(int id) =>
      _action('paket-membership/$id/deactivate');
  Future<PageResult<Map<String, dynamic>>> recycleBin({
    String? type,
    int page = 1,
    String? search,
  }) => _list(
    'recycle-bin',
    page,
    search,
    (value) => (value as Map).cast<String, dynamic>(),
    extra: {'type': type},
  );
  Future<void> restore(String type, int id) =>
      _action('recycle-bin/$type/$id/restore');

  Future<CategoryModel> createCategory(String name) =>
      _save('kategori-produk', {'nama_kategori': name}, CategoryModel.fromJson);
  Future<CategoryModel> updateCategory(int id, String name) => _save(
    'kategori-produk/$id',
    {'nama_kategori': name},
    CategoryModel.fromJson,
    put: true,
  );
  Future<ProductModel> createProduct(Map<String, dynamic> data) =>
      _save('produk', data, ProductModel.fromJson);
  Future<ProductModel> updateProduct(int id, Map<String, dynamic> data) =>
      _save('produk/$id', data, ProductModel.fromJson, put: true);
  Future<SupplierModel> createSupplier(Map<String, dynamic> data) =>
      _save('supplier', data, SupplierModel.fromJson);
  Future<SupplierModel> updateSupplier(int id, Map<String, dynamic> data) =>
      _save('supplier/$id', data, SupplierModel.fromJson, put: true);

  Future<PageResult<T>> _list<T>(
    String path,
    int page,
    String? search,
    T Function(Object?) decoder, {
    Map<String, dynamic>? extra,
  }) async {
    final response = await _api.get<List<Object?>>(
      path,
      queryParameters: {
        'page': page,
        'per_page': 20,
        if (search?.trim().isNotEmpty ?? false) 'search': search,
        ...?extra,
      },
      decoder: (data) => (data as List).toList(),
    );
    return PageResult(
      (response.data ?? const []).map(decoder).toList(),
      PaginationMeta.fromJson(response.meta),
    );
  }

  Future<T> _save<T>(
    String path,
    Map<String, dynamic> data,
    T Function(Object?) decoder, {
    bool put = false,
  }) async {
    final response = put
        ? await _api.put<Object?>(path, data: data)
        : await _api.post<Object?>(path, data: data);
    if (response.data == null) {
      throw StateError('Response master data tidak memiliki data.');
    }
    return decoder(response.data);
  }

  Future<T> _get<T>(String path, T Function(Object?) decoder) async {
    final response = await _api.get<Object?>(path);
    if (response.data == null) {
      throw StateError('Response master data tidak memiliki data.');
    }
    return decoder(response.data);
  }

  Future<void> _action(String path) async {
    await _api.post<Object?>(path);
  }
}

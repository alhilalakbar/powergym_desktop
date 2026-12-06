import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/master_data/data/repositories/master_data_repository.dart';
import 'package:powergym_desktop/features/master_data/presentation/selection/product_selection.dart';
import 'package:powergym_desktop/features/purchasing/requests/data/repositories/purchase_request_repository.dart';
import 'package:powergym_desktop/features/purchasing/requests/data/models/purchase_request_models.dart';
import 'package:powergym_desktop/features/purchasing/requests/presentation/pages/purchase_requests_page.dart';
import 'package:powergym_desktop/shared/selection/selection_data_source.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';

class _Source implements SelectionDataSource<ProductModel> {
  _Source(this.product);
  final ProductModel product;

  @override
  String get title => 'Pilih Produk';
  @override
  String get description => '';
  @override
  String get searchHint => '';
  @override
  String get emptyMessage => '';
  @override
  Future<PageResult<ProductModel>> load({
    required int page,
    required String search,
  }) async => PageResult([
    product,
  ], const PaginationMeta(currentPage: 1, perPage: 1, total: 1, lastPage: 1));
  @override
  List<AppTableColumn<ProductModel>> columns(BuildContext context) => [
    AppTableColumn(
      label: 'Produk',
      width: 200,
      cell: (item, _) => Text(item.name),
    ),
  ];
  @override
  String selectedLabel(ProductModel item) => item.name;
}

class _Repository extends PurchaseRequestRepository {
  _Repository() : super(ApiClient(Dio()));
  int creates = 0;

  @override
  Future<PurchaseRequestModel> create({
    String? reason,
    String? note,
    required List<Map<String, dynamic>> details,
  }) async {
    creates++;
    return PurchaseRequestModel.fromJson({
      'id_permintaan': 1,
      'kode_permintaan': 'PRQ-TEST',
      'status_permintaan': 'pending',
      'tanggal_permintaan': '2026-01-01',
      'details': const [],
    });
  }

  @override
  Future<PurchaseRequestModel> update(
    int id, {
    String? reason,
    String? note,
    required List<Map<String, dynamic>> details,
  }) async {
    creates++;
    return PurchaseRequestModel.fromJson({
      'id_permintaan': id,
      'kode_permintaan': 'PRQ-TEST',
      'status_permintaan': 'pending',
      'tanggal_permintaan': '2026-01-01',
      'details': const [],
    });
  }
}

ProductModel _product(int capacity) => ProductModel(
  id: 1,
  categoryId: 1,
  code: 'PRD-TEST',
  name: 'Test Product',
  price: '10.00',
  stock: 10,
  minimumStock: 1,
  maximumStock: 100,
  reservedStock: 90 - capacity,
  purchaseCapacity: capacity,
  status: 'aktif',
);

ProductModel _unavailableProduct() => ProductModel(
  id: 1,
  categoryId: 1,
  code: 'PRD-TEST',
  name: 'Test Product',
  price: '10.00',
  stock: 10,
  minimumStock: 1,
  maximumStock: 100,
  capacityAvailable: false,
  status: 'aktif',
);

Map<String, dynamic> _json({Object? reserved = 3, Object? capacity = 5}) => {
  'id_produk': 1,
  'id_kategori_produk': 1,
  'kode_produk': 'PRD-TEST',
  'nama_produk': 'Test Product',
  'harga': '10.00',
  'stok': 10,
  'stok_minimum': 1,
  'stok_maksimum': 100,
  'status_produk': 'aktif',
  if (reserved != null) 'stok_dipesan': reserved,
  if (capacity != null) 'kapasitas_pembelian': capacity,
};

class _FailingMasterDataRepository extends MasterDataRepository {
  _FailingMasterDataRepository() : super(ApiClient(Dio()));

  @override
  Future<PageResult<ProductModel>> products({
    int page = 1,
    String? search,
    int? categoryId,
    String status = 'aktif',
    bool lowStockOnly = false,
  }) => Future.error(StateError('capacity source failed'));
}

PurchaseRequestModel _item(ProductModel product) => PurchaseRequestModel(
  id: 1,
  code: 'PRQ-TEST',
  status: 'pending',
  date: '2026-01-01',
  reason: '',
  note: '',
  details: [
    PurchaseRequestDetailModel(
      id: 1,
      productId: product.id,
      product: product,
      requested: 1,
      approved: null,
    ),
  ],
);

void main() {
  test('ProductModel.fromJson marks complete capacity available', () {
    expect(ProductModel.fromJson(_json()).capacityAvailable, isTrue);
  });

  test('ProductModel.fromJson marks missing capacity fields unavailable', () {
    expect(
      ProductModel.fromJson(_json(reserved: null)).capacityAvailable,
      isFalse,
    );
    expect(
      ProductModel.fromJson(_json(capacity: null)).capacityAvailable,
      isFalse,
    );
    expect(
      ProductModel.fromJson(_json(reserved: null, capacity: null))
          .capacityAvailable,
      isFalse,
    );
  });

  test('ProductModel.fromJson marks invalid capacity types unavailable', () {
    final product = ProductModel.fromJson(
      _json(reserved: const {}, capacity: 'invalid'),
    );
    expect(product.capacityAvailable, isFalse);
  });

  test('ProductModel.fromJson rejects non-finite capacity strings', () {
    for (final value in ['NaN', 'Infinity', '-Infinity']) {
      final product = ProductModel.fromJson(_json(capacity: value));
      expect(product.capacityAvailable, isFalse, reason: value);
      expect(product.purchaseCapacity, 0, reason: value);
    }
  });

  test('ProductSelectionDataSource propagates source failure', () async {
    final source = ProductSelectionDataSource(_FailingMasterDataRepository());
    expect(() => source.load(page: 1, search: ''), throwsA(isA<StateError>()));
  });

  testWidgets('capacity zero blocks submit callback', (tester) async {
    final repository = _Repository();
    await tester.pumpWidget(
      MaterialApp(
        home: PurchaseRequestForm(
          repository: repository,
          productSource: _Source(_product(0)),
          item: _item(_product(0)),
        ),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Jumlah diminta'),
      '1',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    expect(repository.creates, 0);
    expect(find.textContaining('tidak dapat diajukan'), findsNWidgets(2));
  });

  testWidgets('quantity above capacity blocks submit callback', (tester) async {
    final repository = _Repository();
    await tester.pumpWidget(
      MaterialApp(
        home: PurchaseRequestForm(
          repository: repository,
          productSource: _Source(_product(5)),
          item: _item(_product(5)),
        ),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Jumlah diminta'),
      '6',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    expect(repository.creates, 0);
    expect(
      find.textContaining(
        'Maksimal pembelian yang dapat diajukan adalah 5 unit',
      ),
      findsNWidgets(2),
    );
  });

  testWidgets(
    'capacity zero blocks submit separately from unavailable capacity',
    (tester) async {
      final zeroRepository = _Repository();
      await tester.pumpWidget(
        MaterialApp(
          home: PurchaseRequestForm(
            repository: zeroRepository,
            productSource: _Source(_product(0)),
            item: _item(_product(0)),
          ),
        ),
      );
      expect(
        find.textContaining('sudah mencapai batas stok maksimum'),
        findsOneWidget,
      );
      expect(find.textContaining('belum tersedia'), findsNothing);

      final unavailableRepository = _Repository();
      final unavailable = _unavailableProduct();
      await tester.pumpWidget(
        MaterialApp(
          home: PurchaseRequestForm(
            key: const ValueKey('unavailable'),
            repository: unavailableRepository,
            productSource: _Source(unavailable),
            item: _item(unavailable),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('belum tersedia'), findsOneWidget);
      expect(
        find.textContaining('sudah mencapai batas stok maksimum'),
        findsNothing,
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Jumlah diminta'),
        '1',
      );
      await tester.tap(find.text('Simpan'));
      await tester.pump();
      expect(unavailableRepository.creates, 0);
    },
  );

  testWidgets('quantity equal to capacity allows submit callback', (
    tester,
  ) async {
    final repository = _Repository();
    final product = _product(5);
    await tester.pumpWidget(
      MaterialApp(
        home: PurchaseRequestForm(
          repository: repository,
          productSource: _Source(product),
          item: _item(product),
        ),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Jumlah diminta'),
      '5',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    expect(repository.creates, 1);
  });

  testWidgets('quantity below capacity allows submit callback', (tester) async {
    final repository = _Repository();
    final product = _product(5);
    await tester.pumpWidget(
      MaterialApp(
        home: PurchaseRequestForm(
          repository: repository,
          productSource: _Source(product),
          item: _item(product),
        ),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Jumlah diminta'),
      '4',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    expect(repository.creates, 1);
  });

  testWidgets('capacity error disappears after quantity is corrected', (
    tester,
  ) async {
    final repository = _Repository();
    final product = _product(5);
    await tester.pumpWidget(
      MaterialApp(
        home: PurchaseRequestForm(
          repository: repository,
          productSource: _Source(product),
          item: _item(product),
        ),
      ),
    );
    final quantity = find.widgetWithText(TextField, 'Jumlah diminta');
    await tester.enterText(quantity, '6');
    await tester.pump();
    expect(
      find.textContaining(
        'Maksimal pembelian yang dapat diajukan adalah 5 unit',
      ),
      findsOneWidget,
    );
    await tester.enterText(quantity, '5');
    await tester.pump();
    expect(
      find.textContaining(
        'Maksimal pembelian yang dapat diajukan adalah 5 unit',
      ),
      findsNothing,
    );
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    expect(repository.creates, 1);
  });
}

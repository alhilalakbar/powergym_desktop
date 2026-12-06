import 'package:flutter/material.dart';

import 'package:powergym_desktop/shared/selection/selection_data_source.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/master_data/data/repositories/master_data_repository.dart';

class CashierProductSelectionDataSource
    implements SelectionDataSource<ProductModel> {
  const CashierProductSelectionDataSource(this.repository);

  final MasterDataRepository repository;

  @override
  String get title => 'Pilih Produk';

  @override
  String get description => 'Cari dan pilih produk aktif untuk transaksi.';

  @override
  String get searchHint => 'Cari kode atau nama produk';

  @override
  String get emptyMessage => 'Produk aktif tidak ditemukan.';

  @override
  Future<PageResult<ProductModel>> load({
    required int page,
    required String search,
  }) => repository.cashierProducts(page: page, search: search);

  @override
  List<AppTableColumn<ProductModel>> columns(BuildContext context) => [
    AppTableColumn(
      label: 'Kode Produk',
      width: 150,
      cell: (item, _) => Text(item.code),
    ),
    AppTableColumn(
      label: 'Nama Produk',
      width: 240,
      cell: (item, _) => Text(item.name),
    ),
    AppTableColumn(
      label: 'Kategori',
      width: 180,
      cell: (item, _) => Text(item.categoryName ?? '—'),
    ),
    AppTableColumn(
      label: 'Stok',
      width: 100,
      numeric: true,
      cell: (item, _) => Text('${item.stock}'),
    ),
    AppTableColumn(
      label: 'Status',
      width: 110,
      cell: (item, _) => AppStatusBadge(item.status),
    ),
  ];

  @override
  String selectedLabel(ProductModel item) => '${item.code} — ${item.name}';
}

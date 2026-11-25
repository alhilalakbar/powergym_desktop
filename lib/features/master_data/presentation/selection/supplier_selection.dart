import 'package:flutter/material.dart';

import 'package:powergym_desktop/shared/selection/selection_data_source.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/master_data/data/repositories/master_data_repository.dart';

class SupplierSelectionDataSource
    implements SelectionDataSource<SupplierModel> {
  const SupplierSelectionDataSource(this.repository);
  final MasterDataRepository repository;

  @override
  String get title => 'Pilih Supplier';
  @override
  String get description => 'Cari dan pilih supplier aktif untuk pembelian.';
  @override
  String get searchHint => 'Cari kode atau nama supplier';
  @override
  String get emptyMessage => 'Supplier aktif tidak ditemukan.';

  @override
  Future<PageResult<SupplierModel>> load({
    required int page,
    required String search,
  }) => repository.suppliers(page: page, search: search);

  @override
  List<AppTableColumn<SupplierModel>> columns(BuildContext context) => [
    AppTableColumn(
      label: 'Kode Supplier',
      width: 150,
      cell: (item, _) => Text(item.code),
    ),
    AppTableColumn(
      label: 'Nama Supplier',
      width: 220,
      cell: (item, _) => Text(item.name),
    ),
    AppTableColumn(
      label: 'Nomor Telepon',
      width: 160,
      cell: (item, _) => Text(item.phone ?? '—'),
    ),
    AppTableColumn(
      label: 'Alamat',
      width: 240,
      cell: (item, _) => Text(item.address ?? '—'),
    ),
    AppTableColumn(
      label: 'Status',
      width: 110,
      cell: (item, _) => AppStatusBadge(item.status),
    ),
  ];

  @override
  String selectedLabel(SupplierModel item) => '${item.code} — ${item.name}';
}

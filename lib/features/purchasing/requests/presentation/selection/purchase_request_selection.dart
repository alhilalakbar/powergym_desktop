import 'package:flutter/material.dart';

import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/shared/selection/selection_data_source.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/features/purchasing/requests/data/models/purchase_request_models.dart';
import 'package:powergym_desktop/features/purchasing/requests/data/repositories/purchase_request_repository.dart';
import 'package:powergym_desktop/shared/models/pagination.dart';

class PurchaseRequestSelectionDataSource
    implements SelectionDataSource<PurchaseRequestModel> {
  const PurchaseRequestSelectionDataSource(this.repository);
  final PurchaseRequestRepository repository;

  @override
  String get title => 'Pilih Permintaan Pembelian';
  @override
  String get description =>
      'Pilih permintaan yang masih memiliki kuota pembelian.';
  @override
  String get searchHint => 'Cari kode, alasan, pengaju, atau produk';
  @override
  String get emptyMessage => 'Permintaan pembelian tersedia tidak ditemukan.';

  @override
  Future<PageResult<PurchaseRequestModel>> load({
    required int page,
    required String search,
  }) => repository.list(
    page: page,
    status: 'disetujui',
    search: search,
    availableForPurchase: true,
  );

  @override
  List<AppTableColumn<PurchaseRequestModel>> columns(BuildContext context) => [
    AppTableColumn(
      label: 'Kode',
      width: 190,
      cell: (item, _) => Text(item.code),
    ),
    AppTableColumn(
      label: 'Tanggal',
      width: 150,
      cell: (item, _) => Text(formatApiDate(item.date)),
    ),
    AppTableColumn(
      label: 'Pengaju',
      width: 180,
      cell: (item, _) => Text(item.applicant ?? '—'),
    ),
    AppTableColumn(
      label: 'Alasan',
      width: 240,
      cell: (item, _) => Text(item.reason.isEmpty ? '—' : item.reason),
    ),
    AppTableColumn(
      label: 'Detail tersedia',
      width: 130,
      numeric: true,
      cell: (item, _) =>
          Text('${item.details.where((d) => d.remaining > 0).length}'),
    ),
  ];

  @override
  String selectedLabel(PurchaseRequestModel item) =>
      '${item.code} — ${item.reason.isEmpty ? 'Permintaan pembelian' : item.reason}';
}

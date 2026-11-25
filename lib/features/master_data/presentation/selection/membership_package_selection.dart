import 'package:flutter/material.dart';

import 'package:powergym_desktop/shared/selection/selection_data_source.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/features/membership_transactions/data/repositories/membership_transaction_repository.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';

class MembershipPackageSelectionDataSource
    implements SelectionDataSource<MembershipPackageModel> {
  const MembershipPackageSelectionDataSource(this.repository);

  final MembershipTransactionRepository repository;

  @override
  String get title => 'Pilih Paket Membership';

  @override
  String get description => 'Hanya paket membership aktif yang dapat dipilih.';

  @override
  String get searchHint => 'Cari kode atau nama paket';

  @override
  String get emptyMessage => 'Paket membership aktif tidak ditemukan.';

  @override
  Future<PageResult<MembershipPackageModel>> load({
    required int page,
    required String search,
  }) => repository.cashierMembershipPackages(page: page, search: search);

  @override
  List<AppTableColumn<MembershipPackageModel>> columns(BuildContext context) =>
      [
        AppTableColumn(
          label: 'Kode Paket',
          width: 150,
          cell: (item, _) => Text(item.code),
        ),
        AppTableColumn(
          label: 'Nama Paket',
          width: 240,
          cell: (item, _) => Text(item.name),
        ),
        AppTableColumn(
          label: 'Durasi',
          width: 110,
          numeric: true,
          cell: (item, _) => Text('${item.duration} bulan'),
        ),
        AppTableColumn(
          label: 'Harga',
          width: 150,
          numeric: true,
          cell: (item, _) => Text(formatRupiah(item.price)),
        ),
        AppTableColumn(
          label: 'Status',
          width: 110,
          cell: (item, _) => AppStatusBadge(item.status),
        ),
      ];

  @override
  String selectedLabel(MembershipPackageModel item) =>
      '${item.name} — ${item.duration} bulan';
}

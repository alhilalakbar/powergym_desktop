import 'package:flutter/material.dart';

import 'package:powergym_desktop/shared/selection/selection_data_source.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/master_data/data/repositories/master_data_repository.dart';

class MemberSelectionDataSource implements SelectionDataSource<MemberModel> {
  const MemberSelectionDataSource(this.repository);

  final MasterDataRepository repository;

  @override
  String get title => 'Pilih Member';

  @override
  String get description => 'Cari dan pilih member untuk transaksi membership.';

  @override
  String get searchHint => 'Cari kode atau nama member';

  @override
  String get emptyMessage => 'Member tidak ditemukan.';

  @override
  Future<PageResult<MemberModel>> load({
    required int page,
    required String search,
  }) => repository.members(page: page, search: search);

  @override
  List<AppTableColumn<MemberModel>> columns(BuildContext context) => [
    AppTableColumn(
      label: 'Kode Member',
      width: 150,
      cell: (item, _) => Text(item.code),
    ),
    AppTableColumn(
      label: 'Nama Member',
      width: 240,
      cell: (item, _) => Text(item.name),
    ),
    AppTableColumn(
      label: 'Tanggal Daftar',
      width: 150,
      cell: (item, _) => Text(item.registrationDate),
    ),
    AppTableColumn(
      label: 'Status',
      width: 110,
      cell: (item, _) => AppStatusBadge(item.status),
    ),
  ];

  @override
  String selectedLabel(MemberModel item) => '${item.code} — ${item.name}';
}

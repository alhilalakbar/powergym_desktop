import 'package:flutter/material.dart';

import 'package:powergym_desktop/shared/selection/selection_data_source.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/master_data/data/repositories/master_data_repository.dart';
import 'package:powergym_desktop/features/rfid_management/data/models/rfid_management_models.dart';
import 'package:powergym_desktop/features/rfid_management/data/repositories/rfid_management_repository.dart';
import 'package:powergym_desktop/features/user_management/data/models/user_management_models.dart';
import 'package:powergym_desktop/features/user_management/data/repositories/user_management_repository.dart';

class CheckinMemberSource implements SelectionDataSource<MemberModel> {
  CheckinMemberSource(this.repository);
  final MasterDataRepository repository;
  @override
  String get title => 'Pilih Member';
  @override
  String get description => 'Cari berdasarkan nama atau kode member.';
  @override
  String get searchHint => 'Cari nama atau kode member';
  @override
  String get emptyMessage => 'Member tidak ditemukan.';
  @override
  Future<PageResult<MemberModel>> load({
    required int page,
    required String search,
  }) => repository.members(page: page, search: search, status: 'aktif');
  @override
  String selectedLabel(MemberModel item) => '${item.name} (${item.code})';
  @override
  List<AppTableColumn<MemberModel>> columns(BuildContext context) => [
    AppTableColumn(label: 'Nama Member', cell: (item, _) => Text(item.name)),
    AppTableColumn(label: 'Kode', cell: (item, _) => Text(item.code)),
    AppTableColumn(
      label: 'Status',
      cell: (item, _) => Text(item.status == 'aktif' ? 'Aktif' : 'Nonaktif'),
    ),
  ];
}

class CheckinOperatorSource implements SelectionDataSource<UserModel> {
  CheckinOperatorSource(this.repository);
  final UserManagementRepository repository;
  @override
  String get title => 'Pilih Operator/Kasir';
  @override
  String get description =>
      'Hanya pengguna dengan role Kasir yang dapat dipilih.';
  @override
  String get searchHint => 'Cari nama pengguna';
  @override
  String get emptyMessage => 'Operator Kasir tidak ditemukan.';
  @override
  Future<PageResult<UserModel>> load({
    required int page,
    required String search,
  }) async {
    final first = await repository.users(page: 1, search: search);
    final users = [...first.items];
    for (var current = 2; current <= first.meta.lastPage; current++) {
      users.addAll(
        (await repository.users(page: current, search: search)).items,
      );
    }
    final filtered = users
        .where((user) => user.role.name.toLowerCase() == 'kasir')
        .toList();
    const pageSize = 20;
    final lastPage = filtered.isEmpty ? 1 : (filtered.length / pageSize).ceil();
    final safePage = page.clamp(1, lastPage);
    final start = (safePage - 1) * pageSize;
    return PageResult(
      filtered.skip(start).take(pageSize).toList(),
      PaginationMeta(
        currentPage: safePage,
        perPage: pageSize,
        total: filtered.length,
        lastPage: lastPage,
      ),
    );
  }

  @override
  String selectedLabel(UserModel item) => '${item.fullName} (Kasir)';
  @override
  List<AppTableColumn<UserModel>> columns(BuildContext context) => [
    AppTableColumn(
      label: 'Nama Lengkap',
      cell: (item, _) => Text(item.fullName),
    ),
    AppTableColumn(label: 'Username', cell: (item, _) => Text(item.username)),
    AppTableColumn(label: 'Role', cell: (item, _) => const Text('Kasir')),
  ];
}

class CheckinRfidSource implements SelectionDataSource<RfidCardModel> {
  CheckinRfidSource(this.repository, this.member);
  final RfidManagementRepository repository;
  final MemberModel member;
  @override
  String get title => 'Pilih Kartu RFID';
  @override
  String get description =>
      'Kartu milik member terpilih. Cari berdasarkan UUID RFID.';
  @override
  String get searchHint => 'Cari UUID RFID';
  @override
  String get emptyMessage => 'Kartu RFID tidak ditemukan.';
  @override
  Future<PageResult<RfidCardModel>> load({
    required int page,
    required String search,
  }) async {
    final first = await repository.cards(member.id, page: 1);
    final cards = [...first.items];
    for (var current = 2; current <= first.meta.lastPage; current++) {
      cards.addAll((await repository.cards(member.id, page: current)).items);
    }
    final term = search.trim().toLowerCase();
    final filtered = term.isEmpty
        ? cards
        : cards.where((card) => card.uid.toLowerCase().contains(term)).toList();
    const pageSize = 20;
    final lastPage = filtered.isEmpty ? 1 : (filtered.length / pageSize).ceil();
    final safePage = page.clamp(1, lastPage);
    final start = (safePage - 1) * pageSize;
    return PageResult(
      filtered.skip(start).take(pageSize).toList(),
      PaginationMeta(
        currentPage: safePage,
        perPage: pageSize,
        total: filtered.length,
        lastPage: lastPage,
      ),
    );
  }

  @override
  String selectedLabel(RfidCardModel item) => item.uid;
  @override
  List<AppTableColumn<RfidCardModel>> columns(BuildContext context) => [
    AppTableColumn(label: 'UUID RFID', cell: (item, _) => Text(item.uid)),
    AppTableColumn(label: 'Pemilik', cell: (item, _) => Text(member.name)),
    AppTableColumn(
      label: 'Status',
      cell: (item, _) => Text(item.status == 'aktif' ? 'Aktif' : 'Nonaktif'),
    ),
  ];
}

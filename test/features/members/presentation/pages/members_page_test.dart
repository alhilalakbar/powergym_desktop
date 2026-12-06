import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/features/authentication/domain/auth_user.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_providers.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_controller.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_state.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/master_data/data/repositories/master_data_repository.dart';
import 'package:powergym_desktop/features/master_data/presentation/providers/master_data_providers.dart';
import 'package:powergym_desktop/features/members/presentation/pages/members_page.dart';

class _TestAuthController extends AuthController {
  _TestAuthController(this.authState);

  final AuthState authState;

  @override
  AuthState build() => authState;
}

class _FakeMasterDataRepository extends MasterDataRepository {
  _FakeMasterDataRepository() : super(ApiClient(Dio()));

  @override
  Future<PageResult<MemberModel>> members({
    int page = 1,
    String? search,
    String status = 'aktif',
  }) async => const PageResult<MemberModel>([
    MemberModel(
      id: 1,
      code: 'MEM-001',
      name: 'Siti Zahra',
      registrationDate: '2026-01-15',
      status: 'aktif',
    ),
  ], PaginationMeta(currentPage: 1, perPage: 20, total: 1, lastPage: 1));
}

AuthState _authenticatedState(String roleName) => AuthState.authenticated(
  AuthUser(
    idPengguna: 1,
    username: 'test.user',
    namaLengkap: 'Test User',
    email: 'test@example.com',
    roleId: 1,
    roleName: roleName,
  ),
);

Widget _testApp(String roleName) => ProviderScope(
  overrides: [
    authControllerProvider.overrideWith(
      () => _TestAuthController(_authenticatedState(roleName)),
    ),
    masterDataRepositoryProvider.overrideWithValue(_FakeMasterDataRepository()),
  ],
  child: const MaterialApp(home: Scaffold(body: MembersPage())),
);

void main() {
  testWidgets('Owner can view members without CRUD controls', (tester) async {
    await tester.pumpWidget(_testApp('Owner'));
    await tester.pumpAndSettle();

    expect(find.text('Siti Zahra'), findsOneWidget);
    expect(find.text('Cari kode atau nama member'), findsOneWidget);
    expect(find.text('Tambah member'), findsNothing);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    expect(find.byIcon(Icons.delete_outline), findsNothing);
    expect(find.text('Aksi'), findsNothing);
  });

  testWidgets('Admin retains all member CRUD controls', (tester) async {
    await tester.pumpWidget(_testApp('Admin'));
    await tester.pumpAndSettle();

    expect(find.text('Siti Zahra'), findsOneWidget);
    expect(find.text('Tambah member'), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);
    expect(find.text('Aksi'), findsOneWidget);
  });
}

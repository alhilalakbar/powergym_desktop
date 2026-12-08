import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/features/authentication/domain/auth_user.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_controller.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_providers.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_state.dart';
import 'package:powergym_desktop/features/notifications/data/models/active_notification_models.dart';
import 'package:powergym_desktop/features/notifications/data/repositories/active_notification_repository.dart';
import 'package:powergym_desktop/features/notifications/presentation/providers/active_notification_providers.dart';

class _TestAuthController extends AuthController {
  @override
  AuthState build() => AuthState.authenticated(
    AuthUser(
      idPengguna: 1,
      username: 'admin',
      namaLengkap: 'Admin',
      email: null,
      roleId: 1,
      roleName: 'Admin',
    ),
  );
}

class _FakeNotificationRepository extends ActiveNotificationRepository {
  _FakeNotificationRepository(this.items) : super(ApiClient(Dio()));

  final List<ActiveNotification> items;
  int unreadCountCalls = 0;

  @override
  Future<List<ActiveNotification>> fetchAll({
    bool includeStockMinimum = true,
  }) async => items;

  @override
  Future<int> unreadCount() async {
    unreadCountCalls++;
    return items
        .where((item) => item.type == 'stock_minimum' && item.readAt == null)
        .length;
  }
}

ActiveNotification _notification({
  required String type,
  required String status,
  required int id,
  String? readAt,
}) => ActiveNotification(
  id: id,
  eventKey: '$type:$id',
  type: type,
  title: type == 'stock_minimum' ? 'Stok Minimum' : 'Purchase Request',
  message: 'message',
  entityType: type == 'stock_minimum' ? 'produk' : 'permintaan_pembelian',
  entityId: id,
  entityCode: 'CODE-$id',
  status: status,
  createdAt: '2026-12-06T00:00:00+07:00',
  productName: type == 'stock_minimum' ? 'Product $id' : null,
  stockActual: type == 'stock_minimum' ? 0 : null,
  stockMinimum: type == 'stock_minimum' ? 5 : null,
  stockShortage: type == 'stock_minimum' ? 5 : null,
  readAt: readAt,
);

void main() {
  test(
    'Admin keeps low-stock and unacknowledged purchase notifications separate',
    () async {
      SharedPreferences.setMockInitialValues({});
      final repository = _FakeNotificationRepository([
        _notification(type: 'stock_minimum', status: 'Perlu restock', id: 10),
        _notification(
          type: 'stock_minimum',
          status: 'Perlu restock',
          id: 11,
          readAt: '2026-12-06T00:01:00+07:00',
        ),
        _notification(
          type: 'purchase_request_approved',
          status: 'disetujui',
          id: 20,
        ),
        _notification(
          type: 'purchase_request_rejected',
          status: 'ditolak',
          id: 21,
        ),
      ]);
      final container = ProviderContainer(
        overrides: [
          authControllerProvider.overrideWith(_TestAuthController.new),
          activeNotificationRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final initial = await container.read(
        activeNotificationControllerProvider.future,
      );

      expect(initial.items.map((item) => item.id), [10, 11, 20, 21]);
      expect(initial.unreadCount, 1);
      expect(repository.unreadCountCalls, 1);
    },
  );

  test(
    'Purchase Request acknowledgement does not remove low-stock notifications',
    () async {
      SharedPreferences.setMockInitialValues({});
      final repository = _FakeNotificationRepository([
        _notification(type: 'stock_minimum', status: 'Perlu restock', id: 10),
        _notification(
          type: 'purchase_request_approved',
          status: 'disetujui',
          id: 20,
        ),
      ]);
      final container = ProviderContainer(
        overrides: [
          authControllerProvider.overrideWith(_TestAuthController.new),
          activeNotificationRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      await container.read(activeNotificationControllerProvider.future);
      await container
          .read(activeNotificationControllerProvider.notifier)
          .acknowledgeDecision(requestId: 20, status: 'disetujui');

      final refreshed = await container.read(
        activeNotificationControllerProvider.future,
      );
      expect(refreshed.items.map((item) => item.id), [10]);
    },
  );
}

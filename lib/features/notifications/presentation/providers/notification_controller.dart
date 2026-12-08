import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/navigation/app_navigation.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_providers.dart';
import 'package:powergym_desktop/features/notifications/data/models/active_notification_models.dart';
import 'package:powergym_desktop/features/notifications/data/local/notification_local_store.dart';
import 'package:powergym_desktop/features/notifications/presentation/providers/active_notification_providers.dart';

class ActiveNotificationState {
  const ActiveNotificationState({
    required this.items,
    this.unreadCount = 0,
    this.isStale = false,
  });

  const ActiveNotificationState.empty() : this(items: const []);

  final List<ActiveNotification> items;
  final int unreadCount;
  final bool isStale;
}

class ActiveNotificationController
    extends AsyncNotifier<ActiveNotificationState> {
  int? _sessionUserId;
  int _sessionGeneration = 0;
  bool _refreshInFlight = false;
  int? _inFlightGeneration;
  NotificationLocalStore? _store;

  @override
  Future<ActiveNotificationState> build() async {
    final auth = ref.watch(authControllerProvider);
    final user = auth.user;
    final generation = ++_sessionGeneration;
    _sessionUserId = auth.isAuthenticated ? user?.idPengguna : null;
    _store = null;

    if (!auth.isAuthenticated || user == null) {
      return const ActiveNotificationState.empty();
    }
    final store = await ref.watch(notificationLocalStoreProvider.future);
    if (!_isCurrent(user.idPengguna, generation)) {
      return const ActiveNotificationState.empty();
    }
    _store = store;
    return _load(user.idPengguna, user.navigationRole, generation);
  }

  Future<void> refresh() async {
    final auth = ref.read(authControllerProvider);
    final user = auth.user;
    if (!auth.isAuthenticated || user == null) {
      _sessionGeneration++;
      _sessionUserId = null;
      state = const AsyncData(ActiveNotificationState.empty());
      return;
    }
    if (_refreshInFlight) return;
    final generation = _sessionGeneration;
    final previous = state.asData?.value;
    state = const AsyncLoading();
    try {
      final store =
          _store ?? await ref.read(notificationLocalStoreProvider.future);
      _store = store;
      state = AsyncData(
        await _load(user.idPengguna, user.navigationRole, generation),
      );
    } catch (error, stackTrace) {
      if (_isCurrent(user.idPengguna, generation)) {
        state = previous == null
            ? AsyncError<ActiveNotificationState>(error, stackTrace)
            : AsyncData(
                ActiveNotificationState(
                  items: previous.items,
                  unreadCount: previous.unreadCount,
                  isStale: true,
                ),
              );
      }
    }
  }

  Future<void> acknowledgeDecision({
    required int requestId,
    required String status,
  }) async {
    final auth = ref.read(authControllerProvider);
    final user = auth.user;
    if (!auth.isAuthenticated ||
        user == null ||
        user.navigationRole != NavigationRole.admin ||
        (status != 'disetujui' && status != 'ditolak')) {
      return;
    }
    final store =
        _store ?? await ref.read(notificationLocalStoreProvider.future);
    _store = store;
    await store!.markAcknowledged(
      userId: user.idPengguna,
      requestId: requestId,
      status: status,
    );
    await refresh();
  }

  Future<void> markRead(ActiveNotification item) async {
    if (item.type != 'stock_minimum') return;
    if (item.id == null) return;
    await ref.read(activeNotificationRepositoryProvider).markRead(item.id!);
    await refresh();
  }

  Future<ActiveNotificationState> _load(
    int userId,
    NavigationRole? role,
    int generation,
  ) async {
    if (role == NavigationRole.kasir || role == null) {
      return const ActiveNotificationState.empty();
    }
    if (_refreshInFlight && _inFlightGeneration == generation) {
      return state.asData?.value ?? const ActiveNotificationState.empty();
    }
    _refreshInFlight = true;
    _inFlightGeneration = generation;
    try {
      final repository = ref.read(activeNotificationRepositoryProvider);
      final items = await repository.fetchAll(
        includeStockMinimum: role == NavigationRole.admin,
      );
      final unreadCount = role == NavigationRole.admin
          ? await repository.unreadCount()
          : 0;
      if (!_isCurrent(userId, generation)) {
        return const ActiveNotificationState.empty();
      }
      final visible = role == NavigationRole.admin
          ? _adminVisibleItems(userId, items)
          : items
                .where((item) => item.status == 'pending')
                .toList(growable: false);
      return ActiveNotificationState(items: visible, unreadCount: unreadCount);
    } finally {
      if (_inFlightGeneration == generation) {
        _refreshInFlight = false;
        _inFlightGeneration = null;
      }
    }
  }

  List<ActiveNotification> _adminVisibleItems(
    int userId,
    List<ActiveNotification> items,
  ) {
    final lowStock = items.where((item) => item.type == 'stock_minimum');
    final purchaseRequests = items.where(
      (item) =>
          item.type.startsWith('purchase_request_') &&
          (item.status == 'disetujui' || item.status == 'ditolak'),
    );
    final unacknowledgedPurchaseRequests = _store!.filterUnacknowledged(
      userId,
      purchaseRequests,
      requestId: (item) => item.entityId,
      status: (item) => item.status,
    );

    return [...lowStock, ...unacknowledgedPurchaseRequests];
  }

  bool _isCurrent(int userId, int generation) =>
      generation == _sessionGeneration &&
      _sessionUserId == userId &&
      ref.read(authControllerProvider).user?.idPengguna == userId;
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:powergym_desktop/core/network/network_providers.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_providers.dart';
import 'package:powergym_desktop/features/notifications/data/repositories/active_notification_repository.dart';
import 'package:powergym_desktop/features/notifications/data/local/notification_local_store.dart';
import 'package:powergym_desktop/features/notifications/presentation/providers/notification_controller.dart';

final activeNotificationRepositoryProvider =
    Provider<ActiveNotificationRepository>(
      (ref) => ActiveNotificationRepository(ref.watch(apiClientProvider)),
    );

final notificationLocalStoreProvider = FutureProvider<NotificationLocalStore>(
  (ref) async => NotificationLocalStore(await SharedPreferences.getInstance()),
);

final activeNotificationControllerProvider =
    AsyncNotifierProvider<
      ActiveNotificationController,
      ActiveNotificationState
    >(ActiveNotificationController.new);

final authenticatedNotificationUserProvider = Provider((ref) {
  final auth = ref.watch(authControllerProvider);
  return auth.isAuthenticated ? auth.user : null;
});

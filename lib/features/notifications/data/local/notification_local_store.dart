import 'package:shared_preferences/shared_preferences.dart';

class NotificationLocalStore {
  const NotificationLocalStore(this._preferences);

  final SharedPreferences _preferences;

  String key({
    required int userId,
    required int requestId,
    required String status,
  }) => 'notification_ack:v1:$userId:purchase-request:$requestId:$status';

  bool isAcknowledged({
    required int userId,
    required int requestId,
    required String status,
  }) =>
      _preferences.getBool(
        key(userId: userId, requestId: requestId, status: status),
      ) ??
      false;

  Future<bool> markAcknowledged({
    required int userId,
    required int requestId,
    required String status,
  }) => _preferences.setBool(
    key(userId: userId, requestId: requestId, status: status),
    true,
  );

  List<T> filterUnacknowledged<T>(
    int userId,
    Iterable<T> items, {
    required int Function(T item) requestId,
    required String Function(T item) status,
  }) => items
      .where(
        (item) => !isAcknowledged(
          userId: userId,
          requestId: requestId(item),
          status: status(item),
        ),
      )
      .toList(growable: false);
}

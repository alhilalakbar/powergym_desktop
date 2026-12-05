import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/features/notifications/data/models/active_notification_models.dart';

class ActiveNotificationRepository {
  const ActiveNotificationRepository(this._api);

  final ApiClient _api;

  Future<List<ActiveNotification>> fetchAll({
    bool includeStockMinimum = true,
  }) async {
    const perPage = 20;
    var page = 1;
    int? lastPage;
    int? total;
    final items = <String, ActiveNotification>{};

    while (lastPage == null || page <= lastPage) {
      final response = await _api.get<List<Object?>>(
        'notifications/active',
        queryParameters: {'page': page, 'per_page': perPage},
        decoder: (data) {
          if (data is! List) {
            throw const FormatException('Invalid active notification data.');
          }
          return data.toList(growable: false);
        },
      );
      if (!response.success || response.data == null) {
        throw ApiException(response.message, errors: response.errors);
      }

      final meta = _paginationMeta(response.meta);
      final responseLastPage = meta['last_page']!;
      final responseCurrentPage = meta['current_page']!;
      final responsePerPage = meta['per_page']!;
      final responseTotal = meta['total']!;
      if (responseCurrentPage != page || responsePerPage != perPage) {
        throw const FormatException('Invalid active notification pagination.');
      }
      if (lastPage != null && lastPage != responseLastPage) {
        throw const FormatException(
          'Active notification pagination changed during fetch.',
        );
      }
      if (total != null && total != responseTotal) {
        throw const FormatException(
          'Active notification total changed during fetch.',
        );
      }
      if (responseLastPage < 1 || page > responseLastPage) {
        throw const FormatException('Invalid active notification page range.');
      }
      lastPage = responseLastPage;
      total = responseTotal;

      for (final value in response.data!) {
        final item = ActiveNotification.fromJson(value);
        items[item.eventKey] = item;
      }
      page++;
    }

    if (includeStockMinimum) await _appendStockMinimum(items);

    return items.values.toList(growable: false);
  }

  Future<void> _appendStockMinimum(
    Map<String, ActiveNotification> items,
  ) async {
    const perPage = 100;
    var page = 1;
    int? lastPage;
    while (lastPage == null || page <= lastPage) {
      final response = await _api.get<List<Object?>>(
        'notifications/stock-minimum',
        queryParameters: {'page': page, 'per_page': perPage},
        decoder: (data) => data is List
            ? data.toList(growable: false)
            : throw const FormatException('Invalid stock notification data.'),
      );
      if (!response.success || response.data == null) {
        throw ApiException(response.message, errors: response.errors);
      }
      final meta = _paginationMeta(response.meta);
      lastPage = meta['last_page'];
      for (final value in response.data!) {
        final item = ActiveNotification.fromJson(value);
        items[item.eventKey] = item;
      }
      page++;
    }
  }

  Future<int> unreadCount() async {
    final response = await _api.get<Map<String, dynamic>>(
      'notifications/stock-minimum/unread-count',
      decoder: (data) => (data as Map).cast<String, dynamic>(),
    );
    if (!response.success || response.data == null) {
      throw ApiException(response.message, errors: response.errors);
    }
    return (response.data!['count'] as num?)?.toInt() ?? 0;
  }

  Future<void> markRead(int id) async {
    final response = await _api.patch<Object?>(
      'notifications/stock-minimum/$id/read',
    );
    if (!response.success) {
      throw ApiException(response.message, errors: response.errors);
    }
  }

  Map<String, int> _paginationMeta(Object? value) {
    if (value is! Map) {
      throw const FormatException('Missing active notification pagination.');
    }
    final map = value.cast<String, dynamic>();
    int read(String key) {
      final item = map[key];
      if (item is! num || item.toInt() < 0) {
        throw FormatException('Invalid active notification metadata: $key');
      }
      return item.toInt();
    }

    return {
      'current_page': read('current_page'),
      'per_page': read('per_page'),
      'total': read('total'),
      'last_page': read('last_page'),
    };
  }
}

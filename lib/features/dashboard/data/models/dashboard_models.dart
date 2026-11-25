import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/formatters/currency_formatter.dart';

class DashboardData {
  const DashboardData({
    required this.role,
    required this.period,
    required this.kpis,
    required this.alerts,
  });

  final String role;
  final DashboardPeriod period;
  final Map<String, dynamic> kpis;
  final List<DashboardAlert> alerts;

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    final role = _requiredString(json, 'role');
    final period = DashboardPeriod.fromJson(_requiredMap(json, 'period'));
    final kpis = _requiredMap(json, 'kpis');
    final alerts = json['alerts'];
    if (alerts is! List) {
      throw const MalformedResponseException(
        'Dashboard alerts field is invalid.',
      );
    }

    return DashboardData(
      role: role,
      period: period,
      kpis: kpis,
      alerts: alerts
          .map((item) => DashboardAlert.fromJson(_mapItem(item, 'alert')))
          .toList(growable: false),
    );
  }

  String money(String key) => _formatMoney(kpis[key]);
  int count(String key) => _toInt(kpis[key]);
  bool get hppComplete => kpis['hpp_complete'] as bool? ?? true;
  String? get productProfit => kpis['product_profit'] as String?;
  bool get purchaseExpenseAvailable =>
      (kpis['purchase_expense'] as Map?)?['available'] as bool? ?? false;
  String get purchaseExpenseLabel =>
      ((kpis['purchase_expense'] as Map?)?['label'] as String?) ??
      'Belum tersedia';
  String get purchaseExpenseAmount {
    final amount = (kpis['purchase_expense'] as Map?)?['amount'];
    return amount == null ? '—' : formatRupiahValue('$amount');
  }

  String get purchaseTotalValue => money('purchase_total_value');
  String get purchaseOutstanding => money('purchase_outstanding');
  String countDisplay(String key) =>
      kpis.containsKey(key) ? '${count(key)}' : '—';

  static String _requiredString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is String && value.isNotEmpty) return value;
    throw MalformedResponseException(
      'Dashboard $key field is missing or invalid.',
    );
  }

  static Map<String, dynamic> _requiredMap(
    Map<String, dynamic> json,
    String key,
  ) {
    final value = json[key];
    if (value is Map) return value.cast<String, dynamic>();
    throw MalformedResponseException(
      'Dashboard $key field is missing or invalid.',
    );
  }

  static Map<String, dynamic> _mapItem(Object? value, String label) {
    if (value is Map) return value.cast<String, dynamic>();
    throw MalformedResponseException('Dashboard $label is invalid.');
  }

  static int _toInt(Object? value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;

  static String _formatMoney(Object? value) {
    if (value == null) return '—';
    if (value is! num && double.tryParse('$value') == null) return '—';
    return formatRupiahValue('$value');
  }
}

class DashboardPeriod {
  const DashboardPeriod({
    required this.type,
    required this.start,
    required this.end,
    required this.timezone,
  });

  final String type;
  final String start;
  final String end;
  final String timezone;

  factory DashboardPeriod.fromJson(Map<String, dynamic> json) {
    final type = json['type'];
    final start = json['start'];
    final end = json['end'];
    final timezone = json['timezone'];
    if (type is! String ||
        type.isEmpty ||
        start is! String ||
        start.isEmpty ||
        end is! String ||
        end.isEmpty ||
        timezone is! String ||
        timezone.isEmpty) {
      throw const MalformedResponseException('Dashboard period is invalid.');
    }
    return DashboardPeriod(
      type: type,
      start: start,
      end: end,
      timezone: timezone,
    );
  }
}

class DashboardAlert {
  const DashboardAlert({required this.key, required this.message});

  final String key;
  final String message;

  factory DashboardAlert.fromJson(Map<String, dynamic> json) {
    final key = json['key'];
    final message = json['message'];
    if (key is! String ||
        key.isEmpty ||
        message is! String ||
        message.isEmpty) {
      throw const MalformedResponseException('Dashboard alert is invalid.');
    }
    return DashboardAlert(key: key, message: message);
  }
}

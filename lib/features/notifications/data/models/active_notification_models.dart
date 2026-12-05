class ActiveNotification {
  const ActiveNotification({
    this.id,
    required this.eventKey,
    required this.type,
    required this.title,
    required this.message,
    required this.entityType,
    required this.entityId,
    required this.entityCode,
    required this.status,
    required this.createdAt,
    this.productName,
    this.stockActual,
    this.stockMinimum,
    this.stockShortage,
    this.readAt,
    this.action,
  });

  final String eventKey;
  final int? id;
  final String type;
  final String title;
  final String message;
  final String entityType;
  final int entityId;
  final String entityCode;
  final String status;
  final String? createdAt;
  final String? productName;
  final int? stockActual;
  final int? stockMinimum;
  final int? stockShortage;
  final String? readAt;
  final String? action;

  factory ActiveNotification.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Invalid active notification item.');
    }
    final map = value.cast<String, dynamic>();
    String requiredString(String key) {
      final item = map[key];
      if (item is! String || item.isEmpty) {
        throw FormatException('Missing active notification field: $key');
      }
      return item;
    }

    final entityId = map['entity_id'];
    if (entityId is! num) {
      throw const FormatException('Invalid active notification entity_id.');
    }
    final createdAt = map['created_at'];
    if (createdAt != null && createdAt is! String) {
      throw const FormatException('Invalid active notification created_at.');
    }

    return ActiveNotification(
      id: (map['id'] as num?)?.toInt(),
      eventKey: requiredString('event_key'),
      type: requiredString('type'),
      title: requiredString('title'),
      message: requiredString('message'),
      entityType: requiredString('entity_type'),
      entityId: entityId.toInt(),
      entityCode: requiredString('entity_code'),
      status: requiredString('status'),
      createdAt: createdAt as String?,
      productName: map['product_name'] as String?,
      stockActual: (map['stock_actual'] as num?)?.toInt(),
      stockMinimum: (map['stock_minimum'] as num?)?.toInt(),
      stockShortage: (map['stock_shortage'] as num?)?.toInt(),
      readAt: map['read_at'] as String?,
      action: map['action'] as String?,
    );
  }
}

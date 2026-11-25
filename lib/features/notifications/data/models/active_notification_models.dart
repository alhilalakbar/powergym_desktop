class ActiveNotification {
  const ActiveNotification({
    required this.eventKey,
    required this.type,
    required this.title,
    required this.message,
    required this.entityType,
    required this.entityId,
    required this.entityCode,
    required this.status,
    required this.createdAt,
  });

  final String eventKey;
  final String type;
  final String title;
  final String message;
  final String entityType;
  final int entityId;
  final String entityCode;
  final String status;
  final String? createdAt;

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
      eventKey: requiredString('event_key'),
      type: requiredString('type'),
      title: requiredString('title'),
      message: requiredString('message'),
      entityType: requiredString('entity_type'),
      entityId: entityId.toInt(),
      entityCode: requiredString('entity_code'),
      status: requiredString('status'),
      createdAt: createdAt as String?,
    );
  }
}

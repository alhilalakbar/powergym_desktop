import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class PendingIdempotencyOperation {
  const PendingIdempotencyOperation({
    required this.key,
    required this.endpoint,
    required this.userId,
    required this.payload,
    required this.payloadHash,
    required this.createdAt,
  });
  final String key, endpoint, payloadHash, createdAt;
  final int userId;
  final Map<String, dynamic> payload;
  Map<String, dynamic> toJson() => {
    'key': key,
    'endpoint': endpoint,
    'userId': userId,
    'payload': payload,
    'payloadHash': payloadHash,
    'createdAt': createdAt,
  };
  factory PendingIdempotencyOperation.fromJson(Map<String, dynamic> json) =>
      PendingIdempotencyOperation(
        key: json['key'] as String,
        endpoint: json['endpoint'] as String,
        userId: (json['userId'] as num).toInt(),
        payload: Map<String, dynamic>.from(json['payload'] as Map),
        payloadHash: json['payloadHash'] as String,
        createdAt: json['createdAt'] as String,
      );
}

class IdempotencyStorage {
  IdempotencyStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();
  static const _keyPrefix = 'power_gym_pending_purchase_create_';
  final FlutterSecureStorage _storage;
  String _key(int userId) => '$_keyPrefix$userId';
  Future<PendingIdempotencyOperation?> read(int userId) async {
    final raw = await _storage.read(key: _key(userId));
    if (raw == null) return null;
    return PendingIdempotencyOperation.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
  }

  Future<void> write(PendingIdempotencyOperation operation) => _storage.write(
    key: _key(operation.userId),
    value: jsonEncode(operation.toJson()),
  );
  Future<void> clear(int userId) => _storage.delete(key: _key(userId));
}

import 'package:powergym_desktop/core/exceptions/app_exception.dart';

class ApiResponse<T> {
  const ApiResponse({
    required this.success,
    required this.message,
    required this.data,
    required this.errors,
    required this.meta,
  });

  final bool success;
  final String message;
  final T? data;
  final Object? errors;
  final Object? meta;

  factory ApiResponse.fromJson(
    Object? json, {
    T Function(Object? data)? decoder,
  }) {
    if (json is! Map<String, dynamic> || json['success'] is! bool) {
      throw const MalformedResponseException();
    }

    final message = json['message'];
    if (message is! String) {
      throw const MalformedResponseException();
    }

    return ApiResponse<T>(
      success: json['success'] as bool,
      message: message,
      data: decoder == null ? json['data'] as T? : decoder(json['data']),
      errors: json['errors'],
      meta: json['meta'],
    );
  }
}

// ignore_for_file: use_null_aware_elements, use_super_parameters

import 'dart:convert';

sealed class AppException implements Exception {
  const AppException(
    this.message, {
    this.statusCode,
    this.errors,
    this.method,
    this.endpoint,
    this.dioType,
    this.errorCode,
    this.responseBody,
    this.rootException,
  });

  final String message;
  final int? statusCode;
  final Object? errors;
  final String? method,
      endpoint,
      dioType,
      errorCode,
      responseBody,
      rootException;

  String get debugDetails {
    final parts = <String>[
      if (statusCode != null) 'HTTP $statusCode',
      if (method != null) method!,
      if (endpoint != null) endpoint!,
      if (message.isNotEmpty) message,
      if (errors != null) 'errors=${_safe(errors)}',
      if (responseBody != null) 'body=$responseBody',
      if (dioType != null) 'dioType=$dioType',
      if (errorCode != null) 'code=$errorCode',
      if (rootException != null) 'root=$rootException',
    ];
    return parts.join(' — ');
  }

  String get userMessage {
    if (statusCode == 400) {
      return _safeBackendMessage(fallback: 'Permintaan tidak dapat diproses.');
    }
    if (statusCode == 401) {
      return _safeBackendMessage(
        fallback: 'Sesi Anda telah berakhir. Silakan masuk kembali.',
      );
    }
    if (statusCode == 403) {
      return _safeBackendMessage(
        fallback: 'Anda tidak memiliki izin untuk melakukan tindakan ini.',
      );
    }
    if (statusCode == 404) {
      return _safeBackendMessage(
        fallback: 'Data yang diminta tidak ditemukan.',
      );
    }
    if (statusCode == 409) {
      return _safeBackendMessage(
        fallback: 'Tindakan tidak dapat dilakukan pada kondisi data saat ini.',
      );
    }
    if (statusCode == 422) {
      return _safeBackendMessage(fallback: 'Data yang dimasukkan belum valid.');
    }
    if (statusCode == 500) return 'Server gagal memproses permintaan.';
    if (statusCode == null && dioType != null) {
      if (dioType == 'connectionTimeout' ||
          dioType == 'sendTimeout' ||
          dioType == 'receiveTimeout' ||
          dioType == 'transformTimeout') {
        return 'Permintaan terlalu lama diproses. Silakan coba lagi.';
      }
      return 'Koneksi ke server bermasalah. Periksa jaringan lalu coba lagi.';
    }
    return _safeBackendMessage(
      fallback: 'Operasi tidak dapat diselesaikan. Silakan coba lagi.',
    );
  }

  @override
  String toString() => message;
}

class ApiException extends AppException {
  const ApiException(
    super.message, {
    super.statusCode,
    super.errors,
    super.method,
    super.endpoint,
    super.dioType,
    super.errorCode,
    super.responseBody,
    super.rootException,
  });
}

class TimeoutException extends AppException {
  const TimeoutException([super.message = 'The request timed out.']);
  const TimeoutException.withContext({
    String message = 'The request timed out.',
    String? method,
    String? endpoint,
    String? dioType,
    String? errorCode,
    String? rootException,
  }) : super(
         message,
         method: method,
         endpoint: endpoint,
         dioType: dioType,
         errorCode: errorCode,
         rootException: rootException,
       );
}

class NetworkException extends AppException {
  const NetworkException([super.message = 'The server could not be reached.']);
  const NetworkException.withContext({
    String message = 'The server could not be reached.',
    String? method,
    String? endpoint,
    String? dioType,
    String? errorCode,
    String? rootException,
  }) : super(
         message,
         method: method,
         endpoint: endpoint,
         dioType: dioType,
         errorCode: errorCode,
         rootException: rootException,
       );
}

class UnauthorizedException extends AppException {
  const UnauthorizedException([String message = 'Authorization is required.'])
    : super(message, statusCode: 401);
  const UnauthorizedException.withContext(
    String message, {
    super.errors,
    super.method,
    super.endpoint,
    super.dioType,
    super.errorCode,
    super.responseBody,
    super.rootException,
  }) : super(message, statusCode: 401);
}

class ForbiddenException extends AppException {
  const ForbiddenException([
    String message = 'You are not allowed to perform this action.',
  ]) : super(message, statusCode: 403);
}

class NotFoundException extends AppException {
  const NotFoundException([
    String message = 'The requested resource was not found.',
  ]) : super(message, statusCode: 404);
}

class ValidationException extends AppException {
  const ValidationException({
    String message = 'The submitted data is invalid.',
    Object? errors,
  }) : super(message, statusCode: 422, errors: errors);
  const ValidationException.withContext({
    String message = 'The submitted data is invalid.',
    Object? errors,
    super.method,
    super.endpoint,
    super.dioType,
    super.errorCode,
    super.responseBody,
    super.rootException,
  }) : super(message, statusCode: 422, errors: errors);
}

class ConflictException extends AppException {
  const ConflictException([
    String message = 'The request conflicts with the current state.',
  ]) : super(message, statusCode: 409);
}

String describeException(Object error) {
  if (error is AppException) {
    return error.userMessage;
  }
  return 'Operasi tidak dapat diselesaikan. Silakan coba lagi.';
}

String formatValidationErrors(Object? errors) {
  if (errors is! Map) return '';
  final messages = <String>[];
  for (final value in errors.values) {
    if (value is Iterable) {
      messages.addAll(
        value
            .whereType<String>()
            .where((message) => message.isNotEmpty)
            .where((message) => !_containsTechnicalMetadata(message)),
      );
    } else if (value is String && value.isNotEmpty) {
      if (!_containsTechnicalMetadata(value)) messages.add(value);
    }
  }
  return messages.join('\n');
}

extension on AppException {
  String _safeBackendMessage({required String fallback}) {
    final candidate = message.trim();
    if (candidate.isEmpty || _containsTechnicalMetadata(candidate)) {
      return fallback;
    }
    return candidate;
  }
}

bool _containsTechnicalMetadata(String value) {
  final lower = value.toLowerCase();
  return lower.contains('dioexception') ||
      lower.contains('diotype=') ||
      lower.contains('stack trace') ||
      lower.contains('traceback') ||
      lower.contains('sqlstate') ||
      lower.contains('sql query') ||
      RegExp(r'\bhttps?://|\b(GET|POST|PUT|PATCH|DELETE)\s+/').hasMatch(value);
}

String _safe(Object? value) {
  try {
    return jsonEncode(value);
  } catch (_) {
    return value.toString();
  }
}

class ServerException extends AppException {
  const ServerException([
    String message = 'The server could not process the request.',
  ]) : super(message, statusCode: 500);
  const ServerException.withContext({
    String message = 'The server could not process the request.',
    super.errors,
    super.method,
    super.endpoint,
    super.dioType,
    super.errorCode,
    super.responseBody,
    super.rootException,
  }) : super(message, statusCode: 500);
}

class MalformedResponseException extends AppException {
  const MalformedResponseException([
    super.message = 'The server returned an invalid response.',
  ]);
  const MalformedResponseException.withContext({
    String message = 'The server returned an invalid response.',
    String? method,
    String? endpoint,
    String? rootException,
  }) : super(
         message,
         method: method,
         endpoint: endpoint,
         rootException: rootException,
       );
}

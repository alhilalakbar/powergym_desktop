import 'dart:developer' as developer;
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/network/api_error_mapper.dart';
import 'package:powergym_desktop/core/network/api_response.dart';

class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  Future<BinaryResponse> getBinary(String path) async {
    try {
      final response = await _dio.get<List<int>>(
        _relativePath(path),
        options: Options(responseType: ResponseType.bytes),
      );
      return BinaryResponse(
        bytes: Uint8List.fromList(response.data ?? const <int>[]),
        contentType: response.headers.value(Headers.contentTypeHeader),
        contentDisposition: response.headers.value('content-disposition'),
      );
    } on DioException catch (error) {
      throw mapDioError(error);
    }
  }

  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    T Function(Object? data)? decoder,
  }) => _request<T>(
    () => _dio.get<dynamic>(
      _relativePath(path),
      queryParameters: queryParameters,
    ),
    decoder: decoder,
  );

  Future<ApiResponse<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    T Function(Object? data)? decoder,
  }) {
    final requestId = _requestId();
    final requestHeaders = <String, dynamic>{
      ...?headers,
      'X-Request-ID': requestId,
    };
    return _request<T>(
      () async {
        final started = DateTime.now().toUtc();
        developer.log(
          'request_started',
          name: 'power_gym.network',
          error: {
            'request_id': requestId,
            'method': 'POST',
            'endpoint': path,
            'idempotency_key': requestHeaders['Idempotency-Key'],
            'started_at': started.toIso8601String(),
          },
        );
        try {
          final response = await _dio.post<dynamic>(
            _relativePath(path),
            data: data,
            queryParameters: queryParameters,
            options: Options(headers: requestHeaders),
          );
          developer.log(
            'response_received',
            name: 'power_gym.network',
            error: {
              'request_id': requestId,
              'endpoint': path,
              'status': response.statusCode,
              'body': sanitizeForLog(response.data),
              'duration_ms': DateTime.now()
                  .toUtc()
                  .difference(started)
                  .inMilliseconds,
            },
          );
          return response;
        } on DioException catch (error) {
          developer.log(
            'transport_failed',
            name: 'power_gym.network',
            error: {
              'request_id': requestId,
              'endpoint': path,
              'dio_type': error.type.name,
              'status': error.response?.statusCode,
              'body': sanitizeForLog(error.response?.data),
              'duration_ms': DateTime.now()
                  .toUtc()
                  .difference(started)
                  .inMilliseconds,
            },
          );
          rethrow;
        }
      },
      decoder: decoder,
      requestId: requestId,
      endpoint: path,
    );
  }

  Future<ApiResponse<T>> put<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    T Function(Object? data)? decoder,
  }) => _request<T>(
    () => _dio.put<dynamic>(
      _relativePath(path),
      data: data,
      queryParameters: queryParameters,
    ),
    decoder: decoder,
  );

  Future<ApiResponse<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    T Function(Object? data)? decoder,
  }) => _request<T>(
    () => _dio.patch<dynamic>(
      _relativePath(path),
      data: data,
      queryParameters: queryParameters,
    ),
    decoder: decoder,
  );

  Future<ApiResponse<T>> postMultipart<T>(
    String path, {
    required String field,
    required String filePath,
    Map<String, dynamic>? fields,
    T Function(Object? data)? decoder,
  }) {
    final form = FormData.fromMap({
      ...?fields,
      field: MultipartFile.fromFileSync(
        filePath,
        filename: File(filePath).uri.pathSegments.last,
      ),
    });
    return post<T>(path, data: form, decoder: decoder);
  }

  Future<ApiResponse<T>> delete<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    T Function(Object? data)? decoder,
  }) => _request<T>(
    () => _dio.delete<dynamic>(
      _relativePath(path),
      data: data,
      queryParameters: queryParameters,
    ),
    decoder: decoder,
  );

  String _relativePath(String path) {
    final normalized = path.trim().replaceFirst(RegExp(r'^/+'), '');
    return normalized;
  }

  Future<ApiResponse<T>> _request<T>(
    Future<Response<dynamic>> Function() request, {
    T Function(Object? data)? decoder,
    String? requestId,
    String? endpoint,
  }) async {
    try {
      final response = await request();
      try {
        return ApiResponse<T>.fromJson(response.data, decoder: decoder);
      } catch (error, stackTrace) {
        developer.log(
          'response_parsing_failed',
          name: 'power_gym.network',
          error: {
            'request_id': requestId,
            'endpoint': endpoint,
            'status': response.statusCode,
            'body': sanitizeForLog(response.data),
            'exception': sanitizeForLog(error.toString()),
          },
          stackTrace: stackTrace,
        );
        rethrow;
      }
    } on AppException {
      rethrow;
    } on DioException catch (error) {
      throw mapDioError(error);
    } on FormatException catch (error) {
      throw MalformedResponseException.withContext(
        message: 'JSON parsing failed: ${error.message}',
        rootException: '${error.runtimeType}: $error',
      );
    }
  }

  String _requestId() =>
      'desktop-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';
}

/// Removes credential-like values before data is passed to diagnostic logs.
///
/// API response bodies are retained for normal decoding, but logs must never
/// contain access tokens, passwords, or authorization material.
Object? sanitizeForLog(Object? value, {String? key}) {
  if (_sensitiveLogKey(key)) return '[REDACTED]';

  if (value is Map) {
    return value.map(
      (entryKey, entryValue) => MapEntry(
        entryKey,
        sanitizeForLog(entryValue, key: entryKey.toString()),
      ),
    );
  }
  if (value is Iterable) {
    return value.map(sanitizeForLog).toList(growable: false);
  }
  if (value is String) return _sanitizeLogString(value);
  return value;
}

bool _sensitiveLogKey(String? key) {
  if (key == null) return false;
  final normalized = key.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  return normalized == 'password' ||
      normalized == 'passwd' ||
      normalized == 'token' ||
      normalized == 'accesstoken' ||
      normalized == 'refreshtoken' ||
      normalized == 'authorization' ||
      normalized == 'credential' ||
      normalized == 'credentials' ||
      normalized == 'secret' ||
      normalized == 'clientsecret';
}

String _sanitizeLogString(String value) {
  final bearerSanitized = value.replaceAll(
    RegExp(r'Bearer\s+[^\s,;]+', caseSensitive: false),
    'Bearer [REDACTED]',
  );
  return bearerSanitized.replaceAllMapped(
    RegExp(
      r'(password|passwd|access[_-]?token|refresh[_-]?token|authorization|'
      r'client[_-]?secret|secret|token)(\s*[:=]\s*)'
      r'(?:Bearer\s+)?[^,\s;}]+',
      caseSensitive: false,
    ),
    (match) => '${match.group(1)}${match.group(2)}[REDACTED]',
  );
}

class BinaryResponse {
  const BinaryResponse({
    required this.bytes,
    this.contentType,
    this.contentDisposition,
  });

  final Uint8List bytes;
  final String? contentType;
  final String? contentDisposition;
}

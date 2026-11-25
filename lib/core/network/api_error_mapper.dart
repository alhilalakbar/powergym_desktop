import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/network/api_response.dart';

AppException mapDioError(Object error) {
  if (error is AppException) return error;
  if (error is! DioException) {
    return ApiException(
      error.toString(),
      rootException: '${error.runtimeType}: $error',
    );
  }

  final context = _context(error);

  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return TimeoutException.withContext(
        message: error.message ?? 'The request timed out.',
        method: context['method'],
        endpoint: context['endpoint'],
        dioType: context['dioType'],
        errorCode: context['errorCode'],
        rootException: context['rootException'],
      );
    case DioExceptionType.connectionError:
      return NetworkException.withContext(
        message: error.message ?? 'The server could not be reached.',
        method: context['method'],
        endpoint: context['endpoint'],
        dioType: context['dioType'],
        errorCode: context['errorCode'],
        rootException: context['rootException'],
      );
    case DioExceptionType.badResponse:
      return _mapResponse(error.response, context: context);
    case DioExceptionType.cancel:
      return NetworkException.withContext(
        message: 'The request was cancelled.',
        method: context['method'],
        endpoint: context['endpoint'],
        dioType: context['dioType'],
        errorCode: context['errorCode'],
        rootException: context['rootException'],
      );
    case DioExceptionType.badCertificate:
    case DioExceptionType.unknown:
      return NetworkException.withContext(
        message: error.message ?? 'The request failed.',
        method: context['method'],
        endpoint: context['endpoint'],
        dioType: context['dioType'],
        errorCode: context['errorCode'],
        rootException: context['rootException'],
      );
  }
}

AppException _mapResponse(
  Response<dynamic>? response, {
  required Map<String, String?> context,
}) {
  final statusCode = response?.statusCode;
  final body = response?.data;
  String? message;
  Object? errors;

  if (body is Map<String, dynamic>) {
    final envelope = _tryParseEnvelope(body);
    message = envelope?.message;
    errors = envelope?.errors;
  }

  final fallback =
      message ??
      (statusCode == null
          ? 'The request could not be completed.'
          : _fallbackMessage(statusCode));
  final fields = {...context, 'responseBody': _bodyText(body)};
  switch (statusCode) {
    case 401:
      return UnauthorizedException.withContext(
        fallback,
        errors: errors,
        method: fields['method'],
        endpoint: fields['endpoint'],
        dioType: fields['dioType'],
        errorCode: fields['errorCode'],
        rootException: fields['rootException'],
        responseBody: fields['responseBody'],
      );
    case 403:
      return ApiException(
        fallback,
        statusCode: 403,
        errors: errors,
        method: fields['method'],
        endpoint: fields['endpoint'],
        dioType: fields['dioType'],
        errorCode: fields['errorCode'],
        rootException: fields['rootException'],
        responseBody: fields['responseBody'],
      );
    case 404:
      return ApiException(
        fallback,
        statusCode: 404,
        errors: errors,
        method: fields['method'],
        endpoint: fields['endpoint'],
        dioType: fields['dioType'],
        errorCode: fields['errorCode'],
        rootException: fields['rootException'],
        responseBody: fields['responseBody'],
      );
    case 409:
      return ApiException(
        fallback,
        statusCode: 409,
        errors: errors,
        method: fields['method'],
        endpoint: fields['endpoint'],
        dioType: fields['dioType'],
        errorCode: fields['errorCode'],
        rootException: fields['rootException'],
        responseBody: fields['responseBody'],
      );
    case 422:
      return ValidationException.withContext(
        message: fallback,
        errors: errors,
        method: fields['method'],
        endpoint: fields['endpoint'],
        dioType: fields['dioType'],
        errorCode: fields['errorCode'],
        rootException: fields['rootException'],
        responseBody: fields['responseBody'],
      );
    case 500:
      return ServerException.withContext(
        message: fallback,
        errors: errors,
        method: fields['method'],
        endpoint: fields['endpoint'],
        dioType: fields['dioType'],
        errorCode: fields['errorCode'],
        rootException: fields['rootException'],
        responseBody: fields['responseBody'],
      );
    default:
      return ApiException(
        fallback,
        statusCode: statusCode,
        errors: errors,
        method: fields['method'],
        endpoint: fields['endpoint'],
        dioType: fields['dioType'],
        errorCode: fields['errorCode'],
        rootException: fields['rootException'],
        responseBody: fields['responseBody'],
      );
  }
}

String _fallbackMessage(int? statusCode) => switch (statusCode) {
  400 => 'Permintaan tidak dapat diproses.',
  401 => 'Sesi Anda telah berakhir. Silakan masuk kembali.',
  403 => 'Anda tidak memiliki izin untuk melakukan tindakan ini.',
  404 => 'Data yang diminta tidak ditemukan.',
  409 => 'Tindakan tidak dapat dilakukan pada kondisi data saat ini.',
  422 => 'Data yang dimasukkan belum valid.',
  500 => 'Server gagal memproses permintaan.',
  _ => 'Operasi tidak dapat diselesaikan. Silakan coba lagi.',
};

Map<String, String?> _context(DioException error) => {
  'method': error.requestOptions.method,
  'endpoint': error.requestOptions.uri.toString(),
  'dioType': error.type.name,
  'errorCode': error.error?.runtimeType.toString(),
  'rootException': error.error?.toString(),
};

String? _bodyText(Object? body) {
  if (body == null) return null;
  if (body is String) return body;
  try {
    return jsonEncode(body);
  } catch (_) {
    return body.toString();
  }
}

ApiResponse<Object?>? _tryParseEnvelope(Map<String, dynamic> body) {
  try {
    return ApiResponse<Object?>.fromJson(body);
  } on AppException {
    return null;
  }
}

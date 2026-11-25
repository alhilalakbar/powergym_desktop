import 'package:dio/dio.dart';

const defaultApiBaseUrl = 'http://localhost:8000/api/v1';

class ApiConfig {
  const ApiConfig({
    this.baseUrl = const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: defaultApiBaseUrl,
    ),
    this.connectTimeout = const Duration(seconds: 10),
    this.sendTimeout = const Duration(seconds: 15),
    this.receiveTimeout = const Duration(seconds: 15),
  });

  final String baseUrl;
  final Duration connectTimeout;
  final Duration sendTimeout;
  final Duration receiveTimeout;

  String get normalizedBaseUrl =>
      baseUrl.trim().replaceFirst(RegExp(r'/+$'), '');

  BaseOptions get options => BaseOptions(
    baseUrl: '$normalizedBaseUrl/',
    connectTimeout: connectTimeout,
    sendTimeout: sendTimeout,
    receiveTimeout: receiveTimeout,
    headers: const {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    },
  );

  String resolve(String path) {
    final normalizedPath = path.trim().replaceFirst(RegExp(r'^/+'), '');
    return '$normalizedBaseUrl/$normalizedPath';
  }
}

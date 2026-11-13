import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/secure_token_storage.dart';
import '../auth/token_storage.dart';
import 'api_client.dart';
import 'api_config.dart';
import 'api_interceptors.dart';

final apiConfigProvider = Provider<ApiConfig>((ref) => const ApiConfig());

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => SecureTokenStorage(),
);

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(ref.watch(apiConfigProvider).options);
  dio.interceptors.add(BearerTokenInterceptor(ref.watch(tokenStorageProvider)));
  return dio;
});

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(ref.watch(dioProvider)),
);

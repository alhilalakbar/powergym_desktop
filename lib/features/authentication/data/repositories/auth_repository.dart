import 'package:powergym_desktop/core/auth/token_storage.dart';
import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/features/authentication/domain/auth_user.dart';
import 'package:powergym_desktop/features/authentication/data/models/auth_models.dart';

class AuthRepository {
  const AuthRepository(this._client, this._tokenStorage);

  final ApiClient _client;
  final TokenStorage _tokenStorage;

  Future<LoginResult> login({
    required String username,
    required String password,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      'auth/login',
      data: {'username': username, 'password': password},
      decoder: (data) => _asMap(data, 'login data'),
    );
    if (!response.success || response.data == null) {
      throw ApiException(response.message, errors: response.errors);
    }

    final result = LoginResult.fromJson(response.data);
    await _tokenStorage.writeToken(result.token);
    return result;
  }

  Future<AuthUser> currentUser() async {
    final response = await _client.get<Map<String, dynamic>>(
      'auth/me',
      decoder: (data) => _asMap(data, 'profile data'),
    );
    if (!response.success || response.data == null) {
      throw ApiException(response.message, errors: response.errors);
    }
    final user = (response.data!['user']);
    return AuthUserJson.fromJson(user);
  }

  Future<void> logout() async {
    try {
      await _client.post<void>('auth/logout');
    } finally {
      await _tokenStorage.deleteToken();
    }
  }

  Future<AuthUser> updateOwnProfile({
    required String name,
    required String username,
    String? email,
  }) async {
    final response = await _client.put<Map<String, dynamic>>(
      'auth/me',
      data: {'nama_lengkap': name, 'username': username, 'email': email},
      decoder: (data) => _asMap(data, 'profile data'),
    );
    if (!response.success || response.data == null) {
      throw ApiException(response.message, errors: response.errors);
    }
    return AuthUserJson.fromJson(response.data!['user']);
  }

  Future<void> changeOwnPassword({
    String? currentPassword,
    required String password,
  }) async {
    final response = await _client.post<void>(
      'auth/change-password',
      data: {
        ...?currentPassword == null
            ? null
            : {'current_password': currentPassword},
        'password': password,
        'password_confirmation': password,
      },
    );
    if (!response.success) {
      throw ApiException(response.message, errors: response.errors);
    }
    await _tokenStorage.deleteToken();
  }

  Future<String?> readToken() => _tokenStorage.readToken();

  Future<void> clearToken() => _tokenStorage.deleteToken();
}

Map<String, dynamic> _asMap(Object? value, String label) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Invalid $label response');
}

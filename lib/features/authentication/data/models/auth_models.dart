import 'package:powergym_desktop/features/authentication/domain/auth_user.dart';

class LoginResult {
  const LoginResult({
    required this.token,
    required this.tokenType,
    required this.user,
  });

  final String token;
  final String tokenType;
  final AuthUser user;

  factory LoginResult.fromJson(Object? json) {
    final map = _asMap(json, 'login data');
    final token = map['token'];
    final tokenType = map['token_type'];
    if (token is! String || token.isEmpty || tokenType != 'Bearer') {
      throw const FormatException('Invalid login response');
    }

    return LoginResult(
      token: token,
      tokenType: tokenType as String,
      user: AuthUserJson.fromJson(map['user']),
    );
  }
}

class AuthUserJson {
  static AuthUser fromJson(Object? json) {
    final map = _asMap(json, 'user');
    final role = _asMap(map['role'], 'user role');
    final id = map['id_pengguna'];
    final username = map['username'];
    final name = map['nama_lengkap'];
    final roleId = role['id_role'];
    final roleName = role['nama_role'];

    if (id is! int ||
        username is! String ||
        name is! String ||
        roleId is! int ||
        roleName is! String) {
      throw const FormatException('Invalid user profile response');
    }

    return AuthUser(
      idPengguna: id,
      username: username,
      namaLengkap: name,
      email: map['email'] as String?,
      roleId: roleId,
      roleName: roleName,
      mustChangePassword: map['wajib_ganti_password'] == true,
    );
  }
}

Map<String, dynamic> _asMap(Object? value, String label) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Invalid $label response');
}

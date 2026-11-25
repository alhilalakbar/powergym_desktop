class UserRoleModel {
  const UserRoleModel({required this.id, required this.name});

  final int id;
  final String name;

  factory UserRoleModel.fromJson(Object? value) {
    final map = (value as Map).cast<String, dynamic>();
    return UserRoleModel(
      id: (map['id_role'] as num).toInt(),
      name: map['nama_role'] as String,
    );
  }
}

class UserModel {
  const UserModel({
    required this.id,
    required this.roleId,
    required this.username,
    required this.fullName,
    required this.email,
    required this.role,
    this.mustChangePassword = false,
  });

  final int id;
  final int roleId;
  final String username;
  final String fullName;
  final String? email;
  final UserRoleModel role;
  final bool mustChangePassword;

  factory UserModel.fromJson(Object? value) {
    final map = (value as Map).cast<String, dynamic>();
    return UserModel(
      id: (map['id_pengguna'] as num).toInt(),
      roleId: (map['id_role'] as num).toInt(),
      username: map['username'] as String,
      fullName: map['nama_lengkap'] as String,
      email: map['email'] as String?,
      role: UserRoleModel.fromJson(map['role']),
      mustChangePassword: map['wajib_ganti_password'] == true,
    );
  }
}

class PasswordResetResult {
  const PasswordResetResult({required this.temporaryPassword});

  final String temporaryPassword;

  factory PasswordResetResult.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Response reset password tidak valid.');
    }

    final temporaryPassword = value['temporary_password'];
    if (temporaryPassword is! String || temporaryPassword.isEmpty) {
      throw const FormatException(
        'Response reset password tidak memiliki temporary_password yang valid.',
      );
    }

    return PasswordResetResult(temporaryPassword: temporaryPassword);
  }
}

// Role IDs are fixed by the backend RoleSeeder; there is intentionally no
// client-side permission system or role_permissions mapping.
const userRoles = <UserRoleModel>[
  UserRoleModel(id: 1, name: 'Owner'),
  UserRoleModel(id: 2, name: 'Admin'),
  UserRoleModel(id: 3, name: 'Kasir'),
];

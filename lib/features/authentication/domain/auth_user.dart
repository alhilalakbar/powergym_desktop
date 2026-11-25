import 'package:powergym_desktop/core/navigation/app_navigation.dart';

class AuthUser {
  const AuthUser({
    required this.idPengguna,
    required this.username,
    required this.namaLengkap,
    required this.email,
    required this.roleId,
    required this.roleName,
    this.mustChangePassword = false,
  });

  final int idPengguna;
  final String username;
  final String namaLengkap;
  final String? email;
  final int roleId;
  final String roleName;
  final bool mustChangePassword;

  NavigationRole? get navigationRole => switch (roleName) {
    'Owner' => NavigationRole.owner,
    'Admin' => NavigationRole.admin,
    'Kasir' => NavigationRole.kasir,
    _ => null,
  };
}

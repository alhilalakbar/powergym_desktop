import 'package:powergym_desktop/features/authentication/domain/auth_user.dart';

enum AuthStatus { initializing, authenticated, unauthenticated, error }

enum AuthErrorContext { login, session }

class AuthState {
  const AuthState._({
    required this.status,
    this.user,
    this.error,
    this.errorContext,
  });

  const AuthState.initializing() : this._(status: AuthStatus.initializing);
  const AuthState.unauthenticated()
    : this._(status: AuthStatus.unauthenticated);
  const AuthState.authenticated(AuthUser user)
    : this._(status: AuthStatus.authenticated, user: user);
  const AuthState.error(
    Object error, {
    AuthErrorContext context = AuthErrorContext.login,
  }) : this._(status: AuthStatus.error, error: error, errorContext: context);

  final AuthStatus status;
  final AuthUser? user;
  final Object? error;
  final AuthErrorContext? errorContext;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null;
}

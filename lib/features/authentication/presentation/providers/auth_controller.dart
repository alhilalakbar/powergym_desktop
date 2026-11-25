import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/features/authentication/data/repositories/auth_repository.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_state.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_providers.dart';

class AuthController extends Notifier<AuthState> {
  bool _restoring = false;
  bool _handlingUnauthorized = false;

  @override
  AuthState build() => const AuthState.initializing();

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  Future<void> restoreSession() async {
    if (_restoring) return;
    _restoring = true;
    state = const AuthState.initializing();
    try {
      final token = await _repository.readToken();
      if (token == null || token.isEmpty) {
        state = const AuthState.unauthenticated();
        return;
      }

      state = AuthState.authenticated(await _repository.currentUser());
    } on UnauthorizedException catch (error) {
      await _repository.clearToken();
      state = AuthState.error(error, context: AuthErrorContext.session);
    } on AppException catch (error) {
      state = AuthState.error(error, context: AuthErrorContext.session);
    } on FormatException catch (error) {
      state = AuthState.error(error, context: AuthErrorContext.session);
    } finally {
      _restoring = false;
    }
  }

  Future<void> login(String username, String password) async {
    state = const AuthState.initializing();
    try {
      final result = await _repository.login(
        username: username,
        password: password,
      );
      state = AuthState.authenticated(result.user);
    } on AppException catch (error) {
      state = AuthState.error(error, context: AuthErrorContext.login);
    } on FormatException catch (error) {
      state = AuthState.error(error, context: AuthErrorContext.login);
    }
  }

  Future<void> logout() async {
    try {
      await _repository.logout();
    } catch (_) {
      // Local credentials are cleared by the repository even when the server
      // cannot be reached. The local session must not remain active.
    } finally {
      state = const AuthState.unauthenticated();
    }
  }

  Future<Object?> updateOwnProfile({
    required String name,
    required String username,
    String? email,
  }) async {
    try {
      final user = await _repository.updateOwnProfile(
        name: name,
        username: username,
        email: email,
      );
      state = AuthState.authenticated(user);
      return user;
    } on AppException catch (error) {
      return error;
    }
  }

  Future<Object?> changeOwnPassword({
    String? currentPassword,
    required String password,
  }) async {
    try {
      await _repository.changeOwnPassword(
        currentPassword: currentPassword,
        password: password,
      );
      state = const AuthState.unauthenticated();
      return null;
    } on AppException catch (error) {
      return error;
    }
  }

  Future<void> handleUnauthorized() async {
    if (_handlingUnauthorized || !state.isAuthenticated) return;
    _handlingUnauthorized = true;
    try {
      await _repository.clearToken();
      state = const AuthState.unauthenticated();
    } finally {
      _handlingUnauthorized = false;
    }
  }

  Future<void> continueToLogin() async {
    await _repository.clearToken();
    state = const AuthState.unauthenticated();
  }
}

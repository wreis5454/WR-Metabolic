import 'package:flutter/foundation.dart';

import '../../models/auth_user.dart';
import '../services/auth_service.dart';

/// Provides centralized authentication state for the entire app.
class AuthProvider extends ChangeNotifier {
  final AuthService _authService;

  AuthUser? _user;
  bool _loading = false;
  String? _errorMessage;

  AuthProvider({AuthService? authService})
      : _authService = authService ?? AuthService();

  AuthUser? get user => _user;
  bool get isLoggedIn => _user != null;
  String get email => _user?.email ?? '';
  bool get loading => _loading;
  String? get errorMessage => _errorMessage;

  void _updateState({
    bool? loading,
    String? errorMessage,
    bool clearError = false,
  }) {
    _loading = loading ?? _loading;
    if (clearError) {
      _errorMessage = null;
    } else if (errorMessage != null) {
      _errorMessage = errorMessage;
    }
    notifyListeners();
  }

  Future<bool> _runUserAction({
    required Future<AuthUser> Function() action,
    required String fallbackErrorMessage,
  }) async {
    _updateState(loading: true, clearError: true);

    try {
      _user = await action();
      _updateState(loading: false);
      return true;
    } on AuthException catch (error) {
      _updateState(loading: false, errorMessage: error.message);
      return false;
    } catch (_) {
      _updateState(loading: false, errorMessage: fallbackErrorMessage);
      return false;
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    return _runUserAction(
      action: () => _authService.login(email: email, password: password),
      fallbackErrorMessage: 'Nao foi possivel entrar agora',
    );
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    return _runUserAction(
      action: () => _authService.register(
        name: name,
        email: email,
        password: password,
      ),
      fallbackErrorMessage: 'Nao foi possivel criar a conta agora',
    );
  }

  Future<void> logout() async {
    await _authService.logout();
    _user = null;
    _updateState(clearError: true);
  }

  Future<void> resetPassword({required String email}) async {
    _updateState(loading: true, clearError: true);

    try {
      await _authService.resetPassword(email: email);
      _updateState(loading: false);
    } on AuthException catch (error) {
      _updateState(loading: false, errorMessage: error.message);
    } catch (_) {
      _updateState(
        loading: false,
        errorMessage: 'Nao foi possivel enviar o link agora',
      );
    }
  }
}

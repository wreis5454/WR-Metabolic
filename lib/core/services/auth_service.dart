import '../../models/auth_user.dart';
import '../../services/api_client.dart';
import '../utils/form_validators.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

class AuthService {
  final ApiClient _client;
  AuthUser? _currentUser;
  bool _initialized = false;

  AuthService({
    ApiClient? client,
  }) : _client = client ?? ApiClient();

  Future<void> ensureInitialized() async {
    if (_initialized) return;
    _initialized = true;
  }

  AuthUser? get currentUser => _currentUser;

  String get currentUserUid => _currentUser?.uid ?? '';

  String _normalizeEmail(String value) => FormValidators.normalizeEmail(value);

  String _normalizePassword(String value) => value.trim();

  AuthUser _decodeUser(
    dynamic decoded, {
    required String fallbackEmail,
    required String fallbackName,
  }) {
    if (decoded is Map) {
      return AuthUser.fromJson(
        decoded.map((key, value) => MapEntry('$key', value)),
        fallbackEmail: fallbackEmail,
        fallbackName: fallbackName,
      );
    }

    return AuthUser(
      uid: _normalizeEmail(fallbackEmail),
      email: _normalizeEmail(fallbackEmail),
      name: fallbackName,
    );
  }

  Future<AuthUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    final trimmedPassword = _normalizePassword(password);
    final normalizedName = name.trim();

    try {
      final decoded = await _client.postJson(
        '/auth/register',
        body: {
          'uid': normalizedEmail,
          'nome': normalizedName.isEmpty ? normalizedEmail : normalizedName,
          'email': normalizedEmail,
          'password': trimmedPassword,
        },
      );

      final user = _decodeUser(
        decoded,
        fallbackEmail: normalizedEmail,
        fallbackName: normalizedName.isEmpty ? normalizedEmail : normalizedName,
      );
      _currentUser = user;
      return user;
    } on ApiException catch (error) {
      throw AuthException(error.message);
    }
  }

  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    try {
      final normalizedEmail = _normalizeEmail(email);
      final decoded = await _client.postJson(
        '/auth/login',
        body: {
          'email': normalizedEmail,
          'password': _normalizePassword(password),
        },
      );

      final user = _decodeUser(
        decoded,
        fallbackEmail: normalizedEmail,
        fallbackName: normalizedEmail,
      );
      _currentUser = user;
      return user;
    } on ApiException catch (error) {
      throw AuthException(error.message);
    }
  }

  Future<void> resetPassword({required String email}) async {
    try {
      await _client.postJson(
        '/auth/password/reset-request',
        body: {'email': _normalizeEmail(email)},
      );
    } on ApiException catch (error) {
      throw AuthException(error.message);
    }
  }

  Future<bool> confirmarResetSenha({
    required String email,
    required String token,
    required String novaSenha,
  }) async {
    try {
      final decoded = await _client.postJson(
        '/auth/password/reset-confirm',
        body: {
          'email': _normalizeEmail(email),
          'token': token.trim(),
          'novaSenha': _normalizePassword(novaSenha),
        },
      );
      return decoded != null && decoded['ok'] == true;
    } on ApiException {
      return false;
    }
  }

  Future<bool> resetPasswordConfirm({
    required String email,
    required String token,
    required String novaSenha,
  }) {
    return confirmarResetSenha(
      email: email,
      token: token,
      novaSenha: novaSenha,
    );
  }

  Future<void> logout() async {
    _currentUser = null;
  }

  Future<String?> solicitarAlteracaoSenha({
    required String email,
    required String novaSenha,
  }) async {
    try {
      final decoded = await _client.postJson(
        '/auth/password/change-request',
        body: {
          'email': _normalizeEmail(email),
          'novaSenha': novaSenha.trim(),
        },
      );
      if (decoded is Map<String, dynamic>) {
        return decoded['token'] as String?;
      }
    } on ApiException {
      return null;
    }
    return null;
  }

  Future<bool> confirmarAlteracaoSenha({
    required String email,
    required String token,
    String? novaSenha,
  }) async {
    try {
      final endpoint = novaSenha != null
          ? '/auth/password/reset-confirm'
          : '/auth/password/change-confirm';
      final decoded = await _client.postJson(
        endpoint,
        body: {
          'email': _normalizeEmail(email),
          'token': token.trim(),
          if (novaSenha != null) 'novaSenha': _normalizePassword(novaSenha),
        },
      );
      return decoded != null && decoded['ok'] == true;
    } on ApiException {
      return false;
    }
  }
}

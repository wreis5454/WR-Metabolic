import 'package:flutter/foundation.dart';

class EmailPreview {
  final String subject;
  final String link;
  final String token;

  const EmailPreview({
    required this.subject,
    required this.link,
    required this.token,
  });
}

class EmailService {
  static const _baseUrl = 'https://meu-app.local/auth';

  static Future<EmailPreview> sendPasswordResetLink({
    required String email,
    required String token,
  }) async {
    final link = Uri.parse('$_baseUrl/reset').replace(
      queryParameters: {'email': email, 'token': token},
    ).toString();

    if (kDebugMode) {
      debugPrint('Reset de senha para $email: $link');
    }

    return EmailPreview(
      subject: 'Recuperacao de senha',
      link: link,
      token: token,
    );
  }

  static Future<EmailPreview> sendPasswordChangeConfirmation({
    required String email,
    required String token,
  }) async {
    final link = Uri.parse('$_baseUrl/change-password').replace(
      queryParameters: {'email': email, 'token': token},
    ).toString();

    if (kDebugMode) {
      debugPrint('Confirmacao de troca de senha para $email: $link');
    }

    return EmailPreview(
      subject: 'Confirmacao de troca de senha',
      link: link,
      token: token,
    );
  }
}

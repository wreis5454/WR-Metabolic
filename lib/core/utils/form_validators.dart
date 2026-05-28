class FormValidators {
  static const minPasswordLength = 6;

  const FormValidators._();

  static String normalizeEmail(String value) => value.trim().toLowerCase();

  static String? validateName(String value) {
    return value.trim().isEmpty ? 'Informe seu nome' : null;
  }

  static String? validateEmail(String value) {
    final email = normalizeEmail(value);
    if (email.isEmpty) return 'Informe seu email';

    final pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    return pattern.hasMatch(email) ? null : 'Informe um email valido';
  }

  static String? validatePassword(String value) {
    return value.trim().length < minPasswordLength
        ? 'A senha precisa ter pelo menos $minPasswordLength caracteres'
        : null;
  }

  static String? validatePasswordConfirmation(
    String password,
    String confirmation,
  ) {
    final passwordError = validatePassword(password);
    if (passwordError != null) return passwordError;

    return password.trim() != confirmation.trim()
        ? 'As senhas nao conferem'
        : null;
  }

  static String? validateSixDigitCode(String value) {
    return RegExp(r'^\d{6}$').hasMatch(value.trim())
        ? null
        : 'O codigo precisa ter 6 digitos';
  }
}

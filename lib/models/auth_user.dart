class AuthUser {
  final String uid;
  final String email;
  final String name;

  const AuthUser({
    required this.uid,
    required this.email,
    required this.name,
  });

  factory AuthUser.fromJson(
    Map<String, dynamic> json, {
    required String fallbackEmail,
    required String fallbackName,
  }) {
    final email = (json['email'] as String?)?.trim().toLowerCase() ??
        fallbackEmail.trim().toLowerCase();
    final name =
        ((json['nome'] as String?) ?? (json['name'] as String?) ?? fallbackName)
            .trim();
    final uid = ((json['uid'] as String?) ?? '${json['id'] ?? ''}').trim();

    return AuthUser(
      uid: uid.isEmpty ? email : uid,
      email: email,
      name: name.isEmpty ? fallbackName : name,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'nome': name,
    };
  }
}

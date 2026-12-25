/// Authenticated session returned by `POST /api/login` and stored locally.
class AuthSession {
  const AuthSession({
    required this.token,
    required this.organisationName,
    required this.organisationCode,
    this.userName,
    this.userEmail,
  });

  final String token;
  final String organisationName;
  final String organisationCode;
  final String? userName;
  final String? userEmail;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final token = json['token'];
    final org = json['organisation'];
    final user = json['user'];

    if (token is! String || token.isEmpty || org is! Map) {
      throw const FormatException('Invalid login response from server.');
    }

    return AuthSession(
      token: token,
      organisationName: (org['name'] ?? '').toString(),
      organisationCode: (org['code'] ?? '').toString(),
      userName: user is Map ? user['name']?.toString() : null,
      userEmail: user is Map ? user['email']?.toString() : null,
    );
  }
}

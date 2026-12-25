import 'package:shared_preferences/shared_preferences.dart';

import '../models/auth_session.dart';

/// Persists the Sanctum Bearer token and organisation metadata across refreshes
/// (Chrome localStorage) and app restarts (Android SharedPreferences).
abstract class AuthStorage {
  Future<AuthSession?> read();
  Future<void> save(AuthSession session);
  Future<void> clear();
}

class SharedPreferencesAuthStorage implements AuthStorage {
  static const _tokenKey = 'auth_token';
  static const _orgNameKey = 'auth_org_name';
  static const _orgCodeKey = 'auth_org_code';
  static const _userNameKey = 'auth_user_name';
  static const _userEmailKey = 'auth_user_email';

  @override
  Future<AuthSession?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) {
      return null;
    }

    return AuthSession(
      token: token,
      organisationName: prefs.getString(_orgNameKey) ?? '',
      organisationCode: prefs.getString(_orgCodeKey) ?? '',
      userName: prefs.getString(_userNameKey),
      userEmail: prefs.getString(_userEmailKey),
    );
  }

  @override
  Future<void> save(AuthSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, session.token);
    await prefs.setString(_orgNameKey, session.organisationName);
    await prefs.setString(_orgCodeKey, session.organisationCode);
    if (session.userName != null) {
      await prefs.setString(_userNameKey, session.userName!);
    } else {
      await prefs.remove(_userNameKey);
    }
    if (session.userEmail != null) {
      await prefs.setString(_userEmailKey, session.userEmail!);
    } else {
      await prefs.remove(_userEmailKey);
    }
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_orgNameKey);
    await prefs.remove(_orgCodeKey);
    await prefs.remove(_userNameKey);
    await prefs.remove(_userEmailKey);
  }
}

import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user.dart';

/// Abstraction for secure credential storage so unit/widget tests can swap
/// in an in-memory implementation without platform channels.
abstract class TokenStore {
  Future<void> saveSession({required String token, required User user});
  Future<String?> readToken();
  Future<User?> readUser();
  Future<void> clearSession();
}

/// Production implementation backed by Android Keystore via flutter_secure_storage.
class FlutterSecureTokenStore implements TokenStore {
  FlutterSecureTokenStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _tokenKey = 'auth_session_token';
  static const _userKey = 'auth_session_user';

  @override
  Future<void> saveSession({required String token, required User user}) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _userKey, value: jsonEncode(user.toJson()));
  }

  @override
  Future<String?> readToken() => _storage.read(key: _tokenKey);

  @override
  Future<User?> readUser() async {
    final raw = await _storage.read(key: _userKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return User.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> clearSession() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userKey);
  }
}

/// Deterministic in-memory token store for automated tests.
class InMemoryTokenStore implements TokenStore {
  String? _token;
  User? _user;

  @override
  Future<void> saveSession({required String token, required User user}) async {
    _token = token;
    _user = user;
  }

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<User?> readUser() async => _user;

  @override
  Future<void> clearSession() async {
    _token = null;
    _user = null;
  }
}

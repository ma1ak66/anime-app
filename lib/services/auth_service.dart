import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sign up / log in / log out with shared_preferences.
///
/// WARNING: passwords stored in shared_preferences are NOT safe (plain text).
/// This is only for practice. Real auth (JWT + secure storage) comes later.
class AuthService extends ChangeNotifier {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const _usersKey = 'users';
  static const _currentUserKey = 'current_user';

  String? _currentUser;
  String? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  /// Call once in main() so the router knows if the user is logged in.
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_currentUserKey);
    if (saved != null && _readUsers(prefs).containsKey(saved)) {
      _currentUser = saved;
    }
  }

  /// Returns false when the username already exists.
  Future<bool> signUp(String username, String password) async {
    final prefs = await SharedPreferences.getInstance();
    final users = _readUsers(prefs);
    final key = _normalize(username);
    if (users.containsKey(key)) return false;
    users[key] = password;
    await prefs.setString(_usersKey, jsonEncode(users));
    return true;
  }

  /// Returns false when username or password is wrong.
  Future<bool> login(String username, String password) async {
    final prefs = await SharedPreferences.getInstance();
    final users = _readUsers(prefs);
    final key = _normalize(username);
    if (users[key] != password) return false;
    await prefs.setString(_currentUserKey, key);
    _currentUser = key;
    notifyListeners(); // the router listens and redirects to /home
    return true;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserKey);
    _currentUser = null;
    notifyListeners(); // the router redirects to /login
  }

  String _normalize(String username) => username.trim().toLowerCase();

  Map<String, String> _readUsers(SharedPreferences prefs) {
    final raw = prefs.getString(_usersKey);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return decoded.map((k, v) => MapEntry(k.toString(), v.toString()));
      }
    } catch (_) {}
    return {};
  }
}

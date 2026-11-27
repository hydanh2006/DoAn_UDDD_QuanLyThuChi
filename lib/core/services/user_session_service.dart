import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class UserSessionService {
  static final UserSessionService _instance = UserSessionService._internal();
  factory UserSessionService() => _instance;
  UserSessionService._internal();

  static const String _currentUserKey = 'current_user';
  static const String _isLoggedInKey = 'is_logged_in';
  static const String _accountsMapKey = 'accounts_map';

  String _currentUsername = 'admin';
  String get currentUsername => _currentUsername;

  /// Tạo khóa lưu trữ riêng biệt cho từng tài khoản
  String userKey(String prefix) => '${prefix}_$_currentUsername';

  Future<bool> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    _currentUsername = prefs.getString(_currentUserKey) ?? 'admin';
    return prefs.getBool(_isLoggedInKey) ?? false;
  }

  Future<Map<String, String>> _getAccountsMap() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_accountsMapKey);
    Map<String, String> accounts = {'admin': '123456'};

    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        decoded.forEach((k, v) {
          accounts[k] = v.toString();
        });
      } catch (_) {}
    } else {
      // Hỗ trợ tương thích ngược với tài khoản đã đăng ký trước đây
      final legacyUser = prefs.getString('saved_username');
      final legacyPass = prefs.getString('saved_password');
      if (legacyUser != null && legacyPass != null && legacyUser.isNotEmpty) {
        accounts[legacyUser] = legacyPass;
      }
    }
    return accounts;
  }

  Future<bool> verifyLogin(String username, String password) async {
    final accounts = await _getAccountsMap();
    return accounts[username] == password;
  }

  Future<void> registerAccount(String username, String password) async {
    final prefs = await SharedPreferences.getInstance();
    final accounts = await _getAccountsMap();
    accounts[username] = password;
    await prefs.setString(_accountsMapKey, jsonEncode(accounts));
  }

  Future<void> loginUser(String username) async {
    final prefs = await SharedPreferences.getInstance();
    _currentUsername = username;
    await prefs.setString(_currentUserKey, username);
    await prefs.setBool(_isLoggedInKey, true);
  }

  Future<void> logoutUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isLoggedInKey, false);
  }

  Future<void> changePassword(String newPassword) async {
    final prefs = await SharedPreferences.getInstance();
    final accounts = await _getAccountsMap();
    accounts[_currentUsername] = newPassword;
    await prefs.setString(_accountsMapKey, jsonEncode(accounts));
  }
}

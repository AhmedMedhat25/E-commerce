import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AuthStorage {
  // Cached instance to avoid repeated async getInstance() calls
  static SharedPreferences? _prefs;

  static Future<SharedPreferences> get _instance async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  // Keys
  static const String _tokenKey = 'user_token';
  static const String _userIdKey = 'user_id';
  static const String _nameKey = 'user_name';
  static const String _phoneKey = 'user_phone';
  static const String _addressKey = 'user_address';
  static const String _themeKey = 'theme_mode';

  // =========================
  // TOKEN & USER ID METHODS
  // =========================

  static Future<void> saveToken(String token) async {
    final prefs = await _instance;
    await prefs.setString(_tokenKey, token);
    final extractedId = extractUserIdFromToken(token);
    if (extractedId != null && extractedId.isNotEmpty) {
      await prefs.setString(_userIdKey, extractedId);
    }
  }

  static Future<String?> getToken() async {
    final prefs = await _instance;
    return prefs.getString(_tokenKey);
  }

  static Future<void> saveUserId(String userId) async {
    final prefs = await _instance;
    await prefs.setString(_userIdKey, userId);
  }

  static Future<String?> getUserId() async {
    final prefs = await _instance;
    final stored = prefs.getString(_userIdKey);
    if (stored != null && stored.isNotEmpty) return stored;

    final token = prefs.getString(_tokenKey);
    if (token != null && token.isNotEmpty) {
      final extracted = extractUserIdFromToken(token);
      if (extracted != null && extracted.isNotEmpty) {
        await prefs.setString(_userIdKey, extracted);
        return extracted;
      }
    }
    return null;
  }

  /// Decodes a JWT payload locally to extract the user ID without a network call.
  static String? extractUserIdFromToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      final normalized = base64Url.normalize(parts[1]);
      final payloadJson = utf8.decode(base64Url.decode(normalized));
      final payload = jsonDecode(payloadJson);
      if (payload is Map<String, dynamic>) {
        return (payload['id'] ?? payload['userId'] ?? payload['_id'])
            ?.toString();
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  static Future<void> removeToken() async {
    final prefs = await _instance;
    await prefs.remove(_tokenKey);
    await prefs.remove(_userIdKey);
  }

  static Future<bool> isUserLoggedIn() async {
    final prefs = await _instance;
    final token = prefs.getString(_tokenKey);
    return token != null && token.isNotEmpty;
  }

  // =========================
  // USER PROFILE METHODS
  // =========================

  static Future<void> saveName(String name) async {
    final prefs = await _instance;
    await prefs.setString(_nameKey, name);
  }

  static Future<void> savePhone(String phone) async {
    final prefs = await _instance;
    await prefs.setString(_phoneKey, phone);
  }

  static Future<void> saveAddress(String address) async {
    final prefs = await _instance;
    await prefs.setString(_addressKey, address);
  }

  static Future<String?> getName() async {
    final prefs = await _instance;
    return prefs.getString(_nameKey);
  }

  static Future<String?> getPhone() async {
    final prefs = await _instance;
    return prefs.getString(_phoneKey);
  }

  static Future<String?> getAddress() async {
    final prefs = await _instance;
    return prefs.getString(_addressKey);
  }

  // =========================
  // THEME METHODS
  // =========================

  static Future<void> saveThemeMode(bool isDark) async {
    final prefs = await _instance;
    await prefs.setBool(_themeKey, isDark);
  }

  static Future<bool> getThemeIsDark() async {
    final prefs = await _instance;
    return prefs.getBool(_themeKey) ?? false;
  }

  // =========================
  // CLEAR ALL
  // =========================

  static Future<void> clearUserData() async {
    final prefs = await _instance;
    await prefs.remove(_tokenKey);
    await prefs.remove(_userIdKey);
    await prefs.remove(_nameKey);
    await prefs.remove(_phoneKey);
    await prefs.remove(_addressKey);
    // Keep theme preference across logouts
  }
}

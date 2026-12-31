import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_service.dart';

class AuthService {
  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'user_data';
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  // REGISTER
  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    String? phone,
    required String password,
    required String role,
  }) async {
    return await ApiService.post(
      '/auth/register',
      body: {
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
        'role': role,
      },
    );
  }

  // LOGIN
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await ApiService.post(
      '/auth/login',
      body: {
        'email': email,
        'password': password,
      },
    );

    final token = response['token'];
    final user = response['user'];

    if (token == null || user == null) {
      throw Exception('Respons login tidak valid');
    }

    // Simpan JWT di secure storage (Keystore/Keychain), bukan SharedPreferences.
    await _secureStorage.write(key: _tokenKey, value: token.toString());

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.setString(_userKey, jsonEncode(user));

    return response;
  }

  // AMBIL TOKEN
  static Future<String?> getToken() async {
    return await _secureStorage.read(key: _tokenKey);
  }

  // AMBIL DATA USER
  static Future<Map<String, dynamic>?> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_userKey);

    if (data == null) return null;

    return jsonDecode(data) as Map<String, dynamic>;
  }

  // CEK MASA BERLAKU TOKEN
  static bool isTokenExpired(String token) {
    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(token.split('.')[1]))),
      );
      final expiresAt = DateTime.fromMillisecondsSinceEpoch(
        (payload['exp'] as num).toInt() * 1000,
      );

      return !DateTime.now().isBefore(expiresAt);
    } catch (_) {
      // Token yang tidak dapat dibaca dianggap tidak berlaku.
      return true;
    }
  }

  // CEK STATUS LOGIN
  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  // LOGOUT
  static Future<void> logout() async {
    await _secureStorage.delete(key: _tokenKey);

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }
}

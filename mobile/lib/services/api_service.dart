import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../utils/api_config.dart';
import 'auth_service.dart';

class ApiService {
  /// Dipanggil otomatis saat request ber-token menerima HTTP 401.
  static VoidCallback? onUnauthorized;

  static Future<Map<String, dynamic>> get(
    String endpoint, {
    String? token,
  }) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}$endpoint'),
      headers: _headers(token),
    );

    return _handleResponse(response, hasToken: _hasToken(token));
  }

  static Future<Map<String, dynamic>> post(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}$endpoint'),
      headers: _headers(token),
      body: jsonEncode(body ?? {}),
    );

    return _handleResponse(response, hasToken: _hasToken(token));
  }

  static Future<Map<String, dynamic>> put(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}$endpoint'),
      headers: _headers(token),
      body: jsonEncode(body ?? {}),
    );

    return _handleResponse(response, hasToken: _hasToken(token));
  }

  static Future<Map<String, dynamic>> patch(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final response = await http.patch(
      Uri.parse('${ApiConfig.baseUrl}$endpoint'),
      headers: _headers(token),
      body: jsonEncode(body ?? {}),
    );

    return _handleResponse(response, hasToken: _hasToken(token));
  }

  static Future<Map<String, dynamic>> delete(
    String endpoint, {
    String? token,
  }) async {
    final response = await http.delete(
      Uri.parse('${ApiConfig.baseUrl}$endpoint'),
      headers: _headers(token),
    );

    return _handleResponse(response, hasToken: _hasToken(token));
  }

  static bool _hasToken(String? token) => token != null && token.isNotEmpty;

  static Map<String, String> _headers(String? token) {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (_hasToken(token)) 'Authorization': 'Bearer $token',
    };
  }

  static Future<Map<String, dynamic>> _handleResponse(
    http.Response response, {
    bool hasToken = false,
  }) async {
    Map<String, dynamic>? decoded;
    try {
      final raw = jsonDecode(response.body);
      if (raw is Map<String, dynamic>) {
        decoded = raw;
      }
    } catch (_) {
      decoded = null;
    }

    if (response.statusCode == 401 && hasToken) {
      await AuthService.logout();
      onUnauthorized?.call();
      throw Exception(
        decoded?['message']?.toString() ??
            'Sesi login telah berakhir. Silakan masuk kembali.',
      );
    }

    if (decoded == null) {
      throw Exception('Format response server tidak valid');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    throw Exception(decoded['message'] ?? 'Terjadi kesalahan pada server');
  }
}

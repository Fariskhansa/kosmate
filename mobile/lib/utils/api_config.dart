import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String _definedBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  @visibleForTesting
  static String resolveBaseUrl({
    required String definedBaseUrl,
    required bool isWeb,
  }) {
    final trimmed = definedBaseUrl.trim();
    if (trimmed.isNotEmpty) {
      return trimmed.replaceFirst(RegExp(r'/+$'), '');
    }

    if (isWeb) {
      return 'http://localhost:8080/api';
    }

    return 'http://10.0.2.2:8080/api';
  }

  static String get baseUrl => resolveBaseUrl(
        definedBaseUrl: _definedBaseUrl,
        isWeb: kIsWeb,
      );

  // Endpoint Authentication
  static String get register => '$baseUrl/auth/register';
  static String get login => '$baseUrl/auth/login';

  // Endpoint Property
  static String get properties => '$baseUrl/properties';

  // Endpoint Room
  static String get rooms => '$baseUrl/rooms';
}

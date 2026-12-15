import 'package:flutter/foundation.dart';

class ApiConfig {
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:8080/api';
    }

    return 'http://10.0.2.2:8080/api';
  }

  // Endpoint Authentication
  static String get register => '$baseUrl/auth/register';
  static String get login => '$baseUrl/auth/login';

  // Endpoint Property
  static String get properties => '$baseUrl/properties';

  // Endpoint Room
  static String get rooms => '$baseUrl/rooms';
}

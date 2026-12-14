
class ApiConfig {
  // Android Emulator
  static const String baseUrl = 'http://10.0.2.2:8080/api';

  // Endpoint Authentication
  static const String register = '$baseUrl/auth/register';
  static const String login = '$baseUrl/auth/login';

  // Endpoint Property
  static const String properties = '$baseUrl/properties';

  // Endpoint Room
  static const String rooms = '$baseUrl/rooms';
}

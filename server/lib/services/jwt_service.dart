import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';

import '../../config/database_config.dart';

class JwtService {
  static String generateToken({
    required int userId,
    required String email,
    required String role,
  }) {
    final jwt = JWT({
      'id': userId,
      'email': email,
      'role': role,
    }, issuer: 'kosmate-api');

    return jwt.sign(
      SecretKey(DatabaseConfig.jwtSecret),
      expiresIn: const Duration(hours: 24),
    );
  }

  static Map<String, dynamic> verifyToken(String token) {
    final jwt = JWT.verify(token, SecretKey(DatabaseConfig.jwtSecret));

    return Map<String, dynamic>.from(jwt.payload);
  }
}

import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../services/jwt_service.dart';

Middleware authMiddleware() {
  return (Handler innerHandler) {
    return (Request request) async {
      final authorization = request.headers['authorization'];

      if (authorization == null || !authorization.startsWith('Bearer ')) {
        return Response(
          401,
          body: jsonEncode({'message': 'Token autentikasi diperlukan'}),
          headers: {'content-type': 'application/json'},
        );
      }

      final token = authorization.substring(7);

      try {
        final payload = JwtService.verifyToken(token);

        final authenticatedRequest = request.change(
          context: {
            'userId': payload['id'],
            'email': payload['email'],
            'role': payload['role'],
          },
        );

        return await innerHandler(authenticatedRequest);
      } catch (e) {
        return Response(
          401,
          body: jsonEncode({
            'message': 'Token tidak valid atau sudah kedaluwarsa',
          }),
          headers: {'content-type': 'application/json'},
        );
      }
    };
  };
}

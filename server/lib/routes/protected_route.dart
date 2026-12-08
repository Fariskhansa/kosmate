import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../middleware/auth_middleware.dart';
import '../middleware/role_middleware.dart';

class ProtectedRoute {
  Handler get handler {
    final router = Router();

    router.get('/pemilik', (Request request) {
      return Response.ok(
        jsonEncode({
          'message': 'Akses berhasil',
          'userId': request.context['userId'],
          'email': request.context['email'],
          'role': request.context['role'],
        }),
        headers: {'content-type': 'application/json'},
      );
    });

    return Pipeline()
        .addMiddleware(authMiddleware())
        .addMiddleware(roleMiddleware(['pemilik']))
        .addHandler(router.call);
  }
}

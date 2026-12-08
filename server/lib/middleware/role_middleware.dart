import 'dart:convert';

import 'package:shelf/shelf.dart';

Middleware roleMiddleware(List<String> allowedRoles) {
  return (Handler innerHandler) {
    return (Request request) async {
      final role = request.context['role'];

      if (role == null || !allowedRoles.contains(role)) {
        return Response(
          403,
          body: jsonEncode({
            'message': 'Kamu tidak memiliki akses ke fitur ini',
          }),
          headers: {'content-type': 'application/json'},
        );
      }

      return await innerHandler(request);
    };
  };
}

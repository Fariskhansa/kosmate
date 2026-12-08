import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../services/auth_service.dart';

class AuthController {
  final AuthService _authService = AuthService();

  Future<Response> register(Request request) async {
    try {
      final body = jsonDecode(await request.readAsString());

      final result = await _authService.register(
        name: body['name']?.toString() ?? '',
        email: body['email']?.toString() ?? '',
        phone: body['phone']?.toString(),
        password: body['password']?.toString() ?? '',
        role: body['role']?.toString() ?? '',
      );

      return Response.ok(
        jsonEncode(result),
        headers: {'content-type': 'application/json'},
      );
    } catch (e) {
      return Response.badRequest(
        body: jsonEncode({
          'message': e.toString().replaceFirst('Exception: ', ''),
        }),
        headers: {'content-type': 'application/json'},
      );
    }
  }

  Future<Response> login(Request request) async {
    try {
      final body = jsonDecode(await request.readAsString());

      final result = await _authService.login(
        email: body['email']?.toString() ?? '',
        password: body['password']?.toString() ?? '',
      );

      return Response.ok(
        jsonEncode(result),
        headers: {'content-type': 'application/json'},
      );
    } catch (e) {
      return Response.badRequest(
        body: jsonEncode({
          'message': e.toString().replaceFirst('Exception: ', ''),
        }),
        headers: {'content-type': 'application/json'},
      );
    }
  }
}

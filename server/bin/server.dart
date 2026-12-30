import 'dart:io';

import 'package:kosmate_server/config/database_config.dart';
import 'package:kosmate_server/routes/auth_route.dart';
import 'package:kosmate_server/routes/bill_route.dart';
import 'package:kosmate_server/routes/complaint_route.dart';
import 'package:kosmate_server/routes/health_route.dart';
import 'package:kosmate_server/routes/payment_route.dart';
import 'package:kosmate_server/routes/property_route.dart';
import 'package:kosmate_server/routes/protected_route.dart';
import 'package:kosmate_server/routes/room_route.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';
import 'package:kosmate_server/routes/tenant_route.dart';

Middleware corsMiddleware() {
  return (Handler innerHandler) {
    return (Request request) async {
      final origin = request.headers['origin'];

      final isAllowedOrigin =
          origin != null &&
          (origin.startsWith('http://localhost:') ||
              origin.startsWith('http://127.0.0.1:'));

      final corsHeaders = <String, String>{
        if (isAllowedOrigin) 'Access-Control-Allow-Origin': origin,
        'Vary': 'Origin',
        'Access-Control-Allow-Methods':
            'GET, POST, PUT, PATCH, DELETE, OPTIONS',
        'Access-Control-Allow-Headers':
            'Origin, Content-Type, Accept, Authorization',
        'Access-Control-Max-Age': '86400',
      };

      if (request.method == 'OPTIONS') {
        return Response(204, headers: corsHeaders);
      }

      final response = await innerHandler(request);

      if (isAllowedOrigin) {
        return response.change(headers: {...response.headers, ...corsHeaders});
      }

      return response;
    };
  };
}

void main() async {
  DatabaseConfig.load();

  final router = Router()
    ..mount('/api/', HealthRoute().router.call)
    ..mount('/api/auth/', AuthRoute().router.call)
    ..mount('/api/protected/', ProtectedRoute().handler)
    ..mount('/api/properties/', PropertyRoute().handler)
    ..mount('/api/rooms/', RoomRoute().handler)
    ..mount('/api/tenants/', TenantRoute().handler)
    ..mount('/api/complaints/', ComplaintRoute().handler)
    ..mount('/api/bills/', BillRoute().handler)
    ..mount('/api/payments/', PaymentRoute().handler);

  final handler = Pipeline()
      .addMiddleware(corsMiddleware())
      .addMiddleware(logRequests())
      .addHandler(router.call);

  final server = await shelf_io.serve(handler, InternetAddress.anyIPv4, 8080);

  print('KosMate API running at http://localhost:${server.port}');
}

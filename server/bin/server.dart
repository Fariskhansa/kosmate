import 'dart:io';

import 'package:kosmate_server/routes/room_route.dart';
import 'package:kosmate_server/routes/property_route.dart';
import 'package:kosmate_server/config/database_config.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';
import 'package:kosmate_server/routes/protected_route.dart';
import 'package:kosmate_server/routes/health_route.dart';
import 'package:kosmate_server/routes/auth_route.dart';

void main() async {
  DatabaseConfig.load(); // Tambahkan baris ini

  final router = Router()
    ..mount('/api/', HealthRoute().router.call)
    ..mount('/api/auth/', AuthRoute().router.call)
    ..mount('/api/protected/', ProtectedRoute().handler)
    ..mount('/api/properties/', PropertyRoute().handler)
    ..mount('/api/rooms/', RoomRoute().handler);

  final handler = Pipeline()
      .addMiddleware(logRequests())
      .addHandler(router.call);

  final server = await shelf_io.serve(handler, InternetAddress.anyIPv4, 8080);

  print('KosMate API running at http://localhost:${server.port}');
}

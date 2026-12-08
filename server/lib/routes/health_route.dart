import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

class HealthRoute {
  Router get router {
    final router = Router();

    router.get('/health', (Request request) {
      return Response.ok(
        '{"status":"success","message":"KosMate API is running"}',
        headers: {'content-type': 'application/json'},
      );
    });

    return router;
  }
}

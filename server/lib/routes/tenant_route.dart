import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../controllers/tenant_controller.dart';
import '../middleware/auth_middleware.dart';
import '../middleware/role_middleware.dart';

class TenantRoute {
  Handler get handler {
    final router = Router();
    final controller = TenantController();

    final ownerOnly = roleMiddleware(['pemilik']);
    final tenantOnly = roleMiddleware(['penghuni']);

    // Pemilik membuat undangan.
    router.post('/invitations', ownerOnly(controller.createInvitation));

    // Penghuni menggunakan kode undangan.
    router.post('/join', tenantOnly(controller.joinRoom));

    // Penghuni melihat informasi kos.
    router.get('/me', tenantOnly(controller.getMyTenancy));

    // Pemilik melihat daftar penghuni kamar.
    router.get('/room/<roomId>', (Request request, String roomId) {
      return ownerOnly(
        (Request req) => controller.getTenantsByRoom(req, roomId),
      )(request);
    });

    // Pemilik mengakhiri masa tinggal penghuni.
    router.put('/<id>/checkout', (Request request, String id) {
      return ownerOnly((Request req) => controller.checkoutTenant(req, id))(
        request,
      );
    });

    return Pipeline().addMiddleware(authMiddleware()).addHandler(router.call);
  }
}

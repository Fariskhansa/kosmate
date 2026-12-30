import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../controllers/bill_controller.dart';
import '../middleware/auth_middleware.dart';
import '../middleware/role_middleware.dart';

class BillRoute {
  Handler get handler {
    final router = Router();
    final controller = BillController();
    final ownerOnly = roleMiddleware(['pemilik']);
    final ownerOrTenant = roleMiddleware(['pemilik', 'penghuni']);

    router.post('/', ownerOnly(controller.createBill));
    router.get('/', ownerOrTenant(controller.getBills));
    router.put('/<id>', (Request request, String id) {
      return ownerOnly((Request req) => controller.updateBill(req, id))(
        request,
      );
    });
    router.get('/<id>', (Request request, String id) {
      return ownerOrTenant((Request req) => controller.getBillDetail(req, id))(
        request,
      );
    });
    router.delete('/<id>', (Request request, String id) {
      return ownerOnly((Request req) => controller.deleteBill(req, id))(
        request,
      );
    });

    return Pipeline().addMiddleware(authMiddleware()).addHandler(router.call);
  }
}

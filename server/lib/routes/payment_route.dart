import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../controllers/payment_controller.dart';
import '../middleware/auth_middleware.dart';
import '../middleware/role_middleware.dart';

class PaymentRoute {
  Handler get handler {
    final router = Router();
    final controller = PaymentController();
    final ownerOnly = roleMiddleware(['pemilik']);
    final tenantOnly = roleMiddleware(['penghuni']);
    final ownerOrTenant = roleMiddleware(['pemilik', 'penghuni']);

    router.post('/confirm', tenantOnly(controller.confirmPayment));
    router.patch('/<id>/verify', (Request request, String id) {
      return ownerOnly((Request req) => controller.verifyPayment(req, id))(
        request,
      );
    });
    router.get('/history', ownerOrTenant(controller.getPaymentHistory));

    return Pipeline().addMiddleware(authMiddleware()).addHandler(router.call);
  }
}

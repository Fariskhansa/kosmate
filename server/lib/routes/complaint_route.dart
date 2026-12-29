import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../controllers/complaint_controller.dart';
import '../middleware/auth_middleware.dart';
import '../middleware/role_middleware.dart';

class ComplaintRoute {
  ComplaintRoute({ComplaintController? controller})
    : _controller = controller ?? ComplaintController();

  final ComplaintController _controller;

  // Rute beserta pembatasan role, tanpa pemeriksaan token.
  Handler get routes {
    final router = Router();

    final ownerOnly = roleMiddleware(['pemilik']);
    final tenantOnly = roleMiddleware(['penghuni']);
    final anyRole = roleMiddleware(['pemilik', 'penghuni']);

    // Penghuni mengirim pengaduan.
    router.post('/', tenantOnly(_controller.createComplaint));

    // Pemilik dan penghuni melihat riwayat pengaduan.
    router.get('/', anyRole(_controller.getComplaints));

    // Pemilik dan penghuni melihat detail pengaduan.
    router.get('/<id>', (Request request, String id) {
      return anyRole((Request req) => _controller.getComplaintDetail(req, id))(
        request,
      );
    });

    // Pemilik memperbarui status pengaduan.
    router.put('/<id>/status', (Request request, String id) {
      return ownerOnly((Request req) => _controller.updateStatus(req, id))(
        request,
      );
    });

    return router.call;
  }

  Handler get handler =>
      Pipeline().addMiddleware(authMiddleware()).addHandler(routes);
}

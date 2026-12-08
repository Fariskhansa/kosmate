import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../controllers/property_controller.dart';
import '../middleware/auth_middleware.dart';
import '../middleware/role_middleware.dart';

class PropertyRoute {
  Handler get handler {
    final router = Router();
    final controller = PropertyController();

    // Mengambil semua properti
    router.get('/', controller.getMyProperties);

    // Mengambil detail properti
    router.get('/<id>', (Request request) {
      return controller.getPropertyDetail(request);
    });

    // Menambahkan properti baru
    router.post('/', controller.createProperty);

    // Memperbarui properti
    router.put('/<id>', (Request request) {
      return controller.updateProperty(request);
    });

    // Menghapus properti
    router.delete('/<id>', (Request request) {
      return controller.deleteProperty(request);
    });

    return Pipeline()
        .addMiddleware(authMiddleware())
        .addMiddleware(roleMiddleware(['pemilik']))
        .addHandler(router.call);
  }
}

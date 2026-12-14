import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../controllers/room_controller.dart';
import '../middleware/auth_middleware.dart';
import '../middleware/role_middleware.dart';

class RoomRoute {
  Handler get handler {
    final router = Router();
    final controller = RoomController();

    // Mengambil semua kamar berdasarkan properti.
    router.get('/property/<propertyId>', (Request request) {
      return controller.getRoomsByProperty(request);
    });

    // Menambahkan kamar ke properti.
    router.post('/property/<propertyId>', (Request request) {
      return controller.createRoom(request);
    });

    // Mengambil detail kamar.
    router.get('/<id>', (Request request) {
      return controller.getRoomDetail(request);
    });

    // Memperbarui kamar.
    router.put('/<id>', (Request request) {
      return controller.updateRoom(request);
    });

    // Menghapus kamar.
    router.delete('/<id>', (Request request) {
      return controller.deleteRoom(request);
    });

    return Pipeline()
        .addMiddleware(authMiddleware())
        .addMiddleware(roleMiddleware(['pemilik']))
        .addHandler(router.call);
  }
}

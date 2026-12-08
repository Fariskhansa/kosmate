import 'package:shelf_router/shelf_router.dart';

import '../controllers/auth_controller.dart';

class AuthRoute {
  Router get router {
    final router = Router();
    final controller = AuthController();

    router.post('/register', controller.register);
    router.post('/login', controller.login);

    return router;
  }
}

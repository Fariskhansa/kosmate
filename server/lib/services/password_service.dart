import 'package:bcrypt/bcrypt.dart';

class PasswordService {
  // Mengubah password menjadi hash sebelum disimpan.
  static String hashPassword(String password) {
    return BCrypt.hashpw(password, BCrypt.gensalt());
  }

  // Memeriksa password saat pengguna login.
  static bool verifyPassword({
    required String password,
    required String passwordHash,
  }) {
    return BCrypt.checkpw(password, passwordHash);
  }
}

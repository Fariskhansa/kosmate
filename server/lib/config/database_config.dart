import 'package:dotenv/dotenv.dart';

class DatabaseConfig {
  static late final DotEnv _env;

  static void load() {
    _env = DotEnv(includePlatformEnvironment: true)..load();
  }

  static String get host => _env['DB_HOST'] ?? 'localhost';

  static int get port => int.parse(_env['DB_PORT'] ?? '3306');

  static String get database => _env['DB_NAME'] ?? 'kosmate_db';

  static String get username => _env['DB_USER'] ?? '';

  static String get password => _env['DB_PASSWORD'] ?? '';

  static String get jwtSecret {
    final secret = _env['JWT_SECRET'];

    if (secret == null || secret.trim().isEmpty) {
      throw StateError('JWT_SECRET belum dikonfigurasi');
    }

    if (secret.length < 32) {
      throw StateError('JWT_SECRET minimal 32 karakter');
    }

    return secret;
  }
}

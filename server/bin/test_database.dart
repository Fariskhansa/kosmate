import 'package:kosmate_server/config/database_config.dart';
import 'package:kosmate_server/database/database_connection.dart';

Future<void> main() async {
  try {
    DatabaseConfig.load();

    final connection = await DatabaseConnection.connect();

    final result = await connection.execute('SELECT DATABASE() AS db');

    print('Koneksi database berhasil!');
    print('Database aktif: ${result.rows.first.assoc()['db']}');

    await connection.close();
  } catch (e) {
    print('Koneksi database gagal: $e');
  }
}

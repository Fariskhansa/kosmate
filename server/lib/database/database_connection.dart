import 'package:mysql_dart/mysql_dart.dart';

import '../config/database_config.dart';

class DatabaseConnection {
  static Future<MySQLConnection> connect() async {
    final connection = await MySQLConnection.createConnection(
      host: DatabaseConfig.host,
      port: DatabaseConfig.port,
      userName: DatabaseConfig.username,
      password: DatabaseConfig.password,
      databaseName: DatabaseConfig.database,
      secure: false,
    );

    await connection.connect();

    return connection;
  }
}

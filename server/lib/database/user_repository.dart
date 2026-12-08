import 'package:kosmate_server/database/database_connection.dart';

class UserRepository {
  Future<void> createUser({
    required String name,
    required String email,
    String? phone,
    required String passwordHash,
    required String role,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      await connection.execute(
        '''
        INSERT INTO users (
          name,
          email,
          phone,
          password_hash,
          role
        ) VALUES (
          :name,
          :email,
          :phone,
          :password_hash,
          :role
        )
        ''',
        {
          'name': name,
          'email': email,
          'phone': phone,
          'password_hash': passwordHash,
          'role': role,
        },
      );
    } finally {
      await connection.close();
    }
  }

  Future<Map<String, dynamic>?> findUserByEmail(String email) async {
    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute(
        'SELECT * FROM users WHERE email = :email LIMIT 1',
        {'email': email},
      );

      if (result.rows.isEmpty) {
        return null;
      }

      return result.rows.first.assoc();
    } finally {
      await connection.close();
    }
  }
}

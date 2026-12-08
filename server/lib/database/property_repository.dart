import 'package:kosmate_server/database/database_connection.dart';

class PropertyRepository {
  // Mengambil semua properti berdasarkan pemilik.
  Future<List<Map<String, dynamic>>> getPropertiesByOwner(int ownerId) async {
    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute(
        '''
        SELECT id, owner_id, name, address, description,
               created_at, updated_at
        FROM properties
        WHERE owner_id = :owner_id
        ORDER BY created_at DESC
        ''',
        {'owner_id': ownerId},
      );

      return result.rows.map((row) => row.assoc()).toList();
    } finally {
      await connection.close();
    }
  }

  // Mengambil detail properti berdasarkan ID dan pemilik.
  Future<Map<String, dynamic>?> getPropertyById({
    required int propertyId,
    required int ownerId,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute(
        '''
        SELECT id, owner_id, name, address, description,
               created_at, updated_at
        FROM properties
        WHERE id = :property_id
          AND owner_id = :owner_id
        LIMIT 1
        ''',
        {'property_id': propertyId, 'owner_id': ownerId},
      );

      if (result.rows.isEmpty) {
        return null;
      }

      return result.rows.first.assoc();
    } finally {
      await connection.close();
    }
  }

  // Menambahkan properti baru.
  Future<void> createProperty({
    required int ownerId,
    required String name,
    required String address,
    String? description,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      await connection.execute(
        '''
        INSERT INTO properties (
          owner_id,
          name,
          address,
          description
        )
        VALUES (
          :owner_id,
          :name,
          :address,
          :description
        )
        ''',
        {
          'owner_id': ownerId,
          'name': name,
          'address': address,
          'description': description,
        },
      );
    } finally {
      await connection.close();
    }
  }

  // Mengubah informasi properti berdasarkan ID dan pemilik.
  Future<bool> updateProperty({
    required int propertyId,
    required int ownerId,
    required String name,
    required String address,
    String? description,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute(
        '''
        UPDATE properties
        SET name = :name,
            address = :address,
            description = :description
        WHERE id = :property_id
          AND owner_id = :owner_id
        ''',
        {
          'name': name,
          'address': address,
          'description': description,
          'property_id': propertyId,
          'owner_id': ownerId,
        },
      );

      return result.affectedRows > BigInt.zero;
    } finally {
      await connection.close();
    }
  }

  Future<bool> deleteProperty({
    required int propertyId,
    required int ownerId,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute(
        '''
      DELETE FROM properties
      WHERE id = :property_id
        AND owner_id = :owner_id
      ''',
        {'property_id': propertyId, 'owner_id': ownerId},
      );

      return result.affectedRows > BigInt.zero;
    } finally {
      await connection.close();
    }
  }
}

import 'package:kosmate_server/database/database_connection.dart';

class RoomRepository {
  // Mengambil semua kamar berdasarkan properti dan pemilik.
  Future<List<Map<String, dynamic>>> getRoomsByProperty({
    required int propertyId,
    required int ownerId,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute(
        '''
        SELECT
          r.id,
          r.property_id,
          r.room_name,
          r.room_type,
          r.price,
          r.capacity,
          r.status,
          r.description,
          r.created_at,
          r.updated_at
        FROM rooms r
        INNER JOIN properties p ON p.id = r.property_id
        WHERE r.property_id = :property_id
          AND p.owner_id = :owner_id
        ORDER BY r.created_at DESC
        ''',
        {'property_id': propertyId, 'owner_id': ownerId},
      );

      return result.rows.map((row) => row.assoc()).toList();
    } finally {
      await connection.close();
    }
  }

  // Mengambil detail kamar berdasarkan ID dan pemilik.
  Future<Map<String, dynamic>?> getRoomById({
    required int roomId,
    required int ownerId,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute(
        '''
        SELECT
          r.id,
          r.property_id,
          r.room_name,
          r.room_type,
          r.price,
          r.capacity,
          r.status,
          r.description,
          r.created_at,
          r.updated_at
        FROM rooms r
        INNER JOIN properties p ON p.id = r.property_id
        WHERE r.id = :room_id
          AND p.owner_id = :owner_id
        LIMIT 1
        ''',
        {'room_id': roomId, 'owner_id': ownerId},
      );

      if (result.rows.isEmpty) {
        return null;
      }

      return result.rows.first.assoc();
    } finally {
      await connection.close();
    }
  }

  // Menambahkan kamar baru ke properti milik pemilik.
  Future<bool> createRoom({
    required int ownerId,
    required int propertyId,
    required String roomName,
    String? roomType,
    required double price,
    int capacity = 1,
    String status = 'tersedia',
    String? description,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute(
        '''
        INSERT INTO rooms (
          property_id,
          room_name,
          room_type,
          price,
          capacity,
          status,
          description
        )
        SELECT
          p.id,
          :room_name,
          :room_type,
          :price,
          :capacity,
          :status,
          :description
        FROM properties p
        WHERE p.id = :property_id
          AND p.owner_id = :owner_id
        ''',
        {
          'room_name': roomName,
          'room_type': roomType,
          'price': price,
          'capacity': capacity,
          'status': status,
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

  // Mengubah informasi kamar.
  Future<bool> updateRoom({
    required int roomId,
    required int ownerId,
    required String roomName,
    String? roomType,
    required double price,
    required int capacity,
    required String status,
    String? description,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute(
        '''
        UPDATE rooms r
        INNER JOIN properties p ON p.id = r.property_id
        SET
          r.room_name = :room_name,
          r.room_type = :room_type,
          r.price = :price,
          r.capacity = :capacity,
          r.status = :status,
          r.description = :description
        WHERE r.id = :room_id
          AND p.owner_id = :owner_id
        ''',
        {
          'room_name': roomName,
          'room_type': roomType,
          'price': price,
          'capacity': capacity,
          'status': status,
          'description': description,
          'room_id': roomId,
          'owner_id': ownerId,
        },
      );

      return result.affectedRows > BigInt.zero;
    } finally {
      await connection.close();
    }
  }

  // Menghapus kamar milik pemilik.
  Future<bool> deleteRoom({required int roomId, required int ownerId}) async {
    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute(
        '''
        DELETE r
        FROM rooms r
        INNER JOIN properties p ON p.id = r.property_id
        WHERE r.id = :room_id
          AND p.owner_id = :owner_id
        ''',
        {'room_id': roomId, 'owner_id': ownerId},
      );

      return result.affectedRows > BigInt.zero;
    } finally {
      await connection.close();
    }
  }
}

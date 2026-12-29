import 'package:kosmate_server/database/database_connection.dart';

class ComplaintRepository {
  static const String _selectComplaint = '''
    SELECT
      c.id,
      c.user_id,
      c.room_id,
      c.title,
      c.description,
      c.status,
      c.response,
      c.created_at,
      c.updated_at,
      u.name AS tenant_name,
      u.phone AS tenant_phone,
      r.room_name,
      p.id AS property_id,
      p.name AS property_name
    FROM complaints c
    INNER JOIN users u ON u.id = c.user_id
    INNER JOIN rooms r ON r.id = c.room_id
    INNER JOIN properties p ON p.id = r.property_id
  ''';

  // Penghuni hanya melihat pengaduannya sendiri, sedangkan pemilik
  // melihat pengaduan dari seluruh properti miliknya.
  String _accessFilter(bool isOwner) =>
      isOwner ? 'p.owner_id = :user_id' : 'c.user_id = :user_id';

  // Menyimpan pengaduan untuk kamar yang sedang ditempati penghuni.
  // Mengembalikan null jika penghuni belum terhubung dengan kamar.
  Future<int?> createComplaint({
    required int userId,
    required String title,
    required String description,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute(
        '''
        INSERT INTO complaints (user_id, room_id, title, description)
        SELECT t.user_id, t.room_id, :title, :description
        FROM tenants t
        WHERE t.user_id = :user_id
          AND t.status = 'aktif'
        LIMIT 1
        ''',
        {'user_id': userId, 'title': title, 'description': description},
      );

      if (result.affectedRows == BigInt.zero) return null;

      return result.lastInsertID.toInt();
    } finally {
      await connection.close();
    }
  }

  // Mengambil daftar pengaduan sesuai hak akses pengguna.
  Future<List<Map<String, dynamic>>> getComplaints({
    required int userId,
    required bool isOwner,
    String? status,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute(
        '''
        $_selectComplaint
        WHERE ${_accessFilter(isOwner)}
        ${status == null ? '' : 'AND c.status = :status'}
        ORDER BY c.created_at DESC, c.id DESC
        ''',
        {'user_id': userId, 'status': ?status},
      );

      return result.rows.map((row) => row.assoc()).toList();
    } finally {
      await connection.close();
    }
  }

  // Mengambil satu pengaduan sesuai hak akses pengguna.
  Future<Map<String, dynamic>?> getComplaintById({
    required int complaintId,
    required int userId,
    required bool isOwner,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute(
        '''
        $_selectComplaint
        WHERE c.id = :complaint_id
          AND ${_accessFilter(isOwner)}
        LIMIT 1
        ''',
        {'complaint_id': complaintId, 'user_id': userId},
      );

      return result.rows.isEmpty ? null : result.rows.first.assoc();
    } finally {
      await connection.close();
    }
  }

  // Memperbarui status hanya jika status di database belum berubah
  // sejak terakhir dibaca. Tanggapan lama dipertahankan jika kosong.
  Future<bool> updateStatus({
    required int complaintId,
    required int ownerId,
    required String currentStatus,
    required String newStatus,
    String? response,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute(
        '''
        UPDATE complaints c
        INNER JOIN rooms r ON r.id = c.room_id
        INNER JOIN properties p ON p.id = r.property_id
        SET c.status = :new_status,
            c.response = COALESCE(:response, c.response)
        WHERE c.id = :complaint_id
          AND p.owner_id = :owner_id
          AND c.status = :current_status
        ''',
        {
          'complaint_id': complaintId,
          'owner_id': ownerId,
          'current_status': currentStatus,
          'new_status': newStatus,
          'response': response,
        },
      );

      return result.affectedRows > BigInt.zero;
    } finally {
      await connection.close();
    }
  }
}

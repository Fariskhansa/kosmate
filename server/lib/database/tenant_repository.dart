import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:kosmate_server/database/database_connection.dart';

class TenantException implements Exception {
  final String message;

  const TenantException(this.message);

  @override
  String toString() => message;
}

class TenantRepository {
  // Membuat kode undangan acak.
  String _generateCode() {
    final random = Random.secure();

    final bytes = List<int>.generate(16, (_) => random.nextInt(256));

    return base64Url.encode(bytes).replaceAll('=', '');
  }

  // Membuat hash kode undangan.
  String _hashCode(String code) {
    return sha256.convert(utf8.encode(code)).toString();
  }

  // Membuat undangan untuk kamar milik pemilik.
  Future<String> createInvitation({
    required int ownerId,
    required int roomId,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      final code = _generateCode();
      final codeHash = _hashCode(code);

      final result = await connection.execute(
        '''
        INSERT INTO tenant_invitations (
          room_id,
          code_hash,
          expires_at
        )
        SELECT
          r.id,
          :code_hash,
          DATE_ADD(UTC_TIMESTAMP(), INTERVAL 24 HOUR)
        FROM rooms r
        INNER JOIN properties p ON p.id = r.property_id
        WHERE r.id = :room_id
          AND p.owner_id = :owner_id
          AND r.status != 'perbaikan'
          AND (
            SELECT COUNT(*)
            FROM tenants t
            WHERE t.room_id = r.id
              AND t.status = 'aktif'
          ) < COALESCE(r.capacity, 1)
        ''',
        {'room_id': roomId, 'owner_id': ownerId, 'code_hash': codeHash},
      );

      if (result.affectedRows == BigInt.zero) {
        throw TenantException(
          'Kamar tidak ditemukan atau tidak dapat menerima penghuni',
        );
      }

      return code;
    } finally {
      await connection.close();
    }
  }

  Future<List<Map<String, dynamic>>> getTenantsByRoom({
    required int ownerId,
    required int roomId,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute(
        '''
      SELECT
        t.id,
        t.user_id,
        t.room_id,
        u.name,
        u.email,
        u.phone,
        r.room_name,
        t.start_date,
        t.end_date,
        t.status
      FROM tenants t
      INNER JOIN users u ON u.id = t.user_id
      INNER JOIN rooms r ON r.id = t.room_id
      INNER JOIN properties p ON p.id = r.property_id
      WHERE t.room_id = :room_id
        AND p.owner_id = :owner_id
      ORDER BY
        CASE WHEN t.status = 'aktif' THEN 0 ELSE 1 END,
        t.start_date DESC
      ''',
        {'owner_id': ownerId, 'room_id': roomId},
      );

      return result.rows.map((row) => row.assoc()).toList();
    } finally {
      await connection.close();
    }
  }

  Future<Map<String, dynamic>?> getMyTenancy({required int userId}) async {
    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute(
        '''
      SELECT
        t.id,
        t.user_id,
        t.room_id,
        p.id AS property_id,
        p.name AS property_name,
        p.address AS property_address,
        r.room_name,
        r.room_type,
        r.price,
        r.capacity,
        r.description AS room_description,
        u.name AS owner_name,
        u.phone AS owner_phone,
        t.start_date,
        t.status
      FROM tenants t
      INNER JOIN rooms r ON r.id = t.room_id
      INNER JOIN properties p ON p.id = r.property_id
      INNER JOIN users u ON u.id = p.owner_id
      WHERE t.user_id = :user_id
        AND t.status = 'aktif'
      LIMIT 1
      ''',
        {'user_id': userId},
      );

      if (result.rows.isEmpty) {
        return null;
      }

      return result.rows.first.assoc();
    } finally {
      await connection.close();
    }
  }

  Future<void> checkoutTenant({
    required int ownerId,
    required int tenantId,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      await connection.execute('START TRANSACTION');

      try {
        // Memeriksa penghuni dan kepemilikan kamar.
        final tenantResult = await connection.execute(
          '''
        SELECT t.id, t.room_id
        FROM tenants t
        INNER JOIN rooms r ON r.id = t.room_id
        INNER JOIN properties p ON p.id = r.property_id
        WHERE t.id = :tenant_id
          AND p.owner_id = :owner_id
          AND t.status = 'aktif'
        FOR UPDATE
        ''',
          {'tenant_id': tenantId, 'owner_id': ownerId},
        );

        if (tenantResult.rows.isEmpty) {
          throw TenantException('Penghuni aktif tidak ditemukan');
        }

        final tenant = tenantResult.rows.first.assoc();
        final roomId = int.parse(tenant['room_id'].toString());

        // Mengakhiri masa tinggal penghuni.
        await connection.execute(
          '''
        UPDATE tenants
        SET status = 'keluar',
            end_date = CURRENT_DATE
        WHERE id = :tenant_id
        ''',
          {'tenant_id': tenantId},
        );

        // Memeriksa apakah masih ada penghuni aktif di kamar.
        final remainingTenants = await connection.execute(
          '''
        SELECT id
        FROM tenants
        WHERE room_id = :room_id
          AND status = 'aktif'
        FOR UPDATE
        ''',
          {'room_id': roomId},
        );

        final roomStatus = remainingTenants.rows.isEmpty
            ? 'tersedia'
            : 'terisi';

        // Memperbarui status kamar, kecuali sedang perbaikan.
        await connection.execute(
          '''
        UPDATE rooms
        SET status = :status
        WHERE id = :room_id
          AND status != 'perbaikan'
        ''',
          {'status': roomStatus, 'room_id': roomId},
        );

        await connection.execute('COMMIT');
      } catch (e) {
        await connection.execute('ROLLBACK');
        rethrow;
      }
    } finally {
      await connection.close();
    }
  }

  Future<void> redeemInvitation({
    required int userId,
    required String code,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      await connection.execute('START TRANSACTION');

      try {
        // Memastikan akun yang menggunakan kode adalah penghuni.
        final userResult = await connection.execute(
          '''
        SELECT id
        FROM users
        WHERE id = :user_id
          AND role = 'penghuni'
        FOR UPDATE
        ''',
          {'user_id': userId},
        );

        if (userResult.rows.isEmpty) {
          throw TenantException('Akun penghuni tidak ditemukan');
        }

        // Memeriksa dan mengunci undangan beserta kamar.
        final invitationResult = await connection.execute(
          '''
        SELECT
          i.id AS invitation_id,
          r.id AS room_id,
          r.capacity,
          r.status
        FROM tenant_invitations i
        INNER JOIN rooms r ON r.id = i.room_id
        WHERE i.code_hash = :code_hash
          AND i.used_at IS NULL
          AND i.used_by IS NULL
          AND i.expires_at > UTC_TIMESTAMP()
        FOR UPDATE
        ''',
          {'code_hash': _hashCode(code.trim())},
        );

        if (invitationResult.rows.isEmpty) {
          throw TenantException(
            'Kode undangan tidak valid, kedaluwarsa, atau sudah digunakan',
          );
        }

        final invitation = invitationResult.rows.first.assoc();

        final roomId = int.parse(invitation['room_id'].toString());

        final invitationId = int.parse(invitation['invitation_id'].toString());

        final capacity = int.tryParse(invitation['capacity'].toString()) ?? 1;

        if (invitation['status'] == 'perbaikan') {
          throw TenantException('Kamar sedang dalam perbaikan');
        }

        // Memastikan penghuni belum menempati kamar lain.
        final existingTenant = await connection.execute(
          '''
        SELECT id
        FROM tenants
        WHERE user_id = :user_id
          AND status = 'aktif'
        FOR UPDATE
        ''',
          {'user_id': userId},
        );

        if (existingTenant.rows.isNotEmpty) {
          throw TenantException('Kamu sudah terdaftar sebagai penghuni aktif');
        }

        // Memeriksa kapasitas kamar.
        final activeTenants = await connection.execute(
          '''
        SELECT id
        FROM tenants
        WHERE room_id = :room_id
          AND status = 'aktif'
        FOR UPDATE
        ''',
          {'room_id': roomId},
        );

        if (activeTenants.rows.length >= capacity) {
          throw TenantException('Kapasitas kamar sudah penuh');
        }

        // Menandai undangan sebagai sudah digunakan.
        final redeemed = await connection.execute(
          '''
        UPDATE tenant_invitations
        SET used_by = :user_id,
            used_at = CURRENT_TIMESTAMP
        WHERE id = :invitation_id
          AND used_at IS NULL
          AND used_by IS NULL
          AND expires_at > UTC_TIMESTAMP()
        ''',
          {'user_id': userId, 'invitation_id': invitationId},
        );

        if (redeemed.affectedRows == BigInt.zero) {
          throw TenantException('Kode undangan sudah tidak berlaku');
        }

        // Menyimpan penghuni baru.
        await connection.execute(
          '''
        INSERT INTO tenants (
          user_id,
          room_id,
          start_date,
          status
        )
        VALUES (
          :user_id,
          :room_id,
          CURRENT_DATE,
          'aktif'
        )
        ''',
          {'user_id': userId, 'room_id': roomId},
        );

        // Memperbarui status kamar.
        await connection.execute(
          '''
        UPDATE rooms
        SET status = 'terisi'
        WHERE id = :room_id
        ''',
          {'room_id': roomId},
        );

        await connection.execute('COMMIT');
      } catch (e) {
        await connection.execute('ROLLBACK');
        rethrow;
      }
    } finally {
      await connection.close();
    }
  }
}

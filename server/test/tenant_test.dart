import 'dart:convert';

import 'package:kosmate_server/config/database_config.dart';
import 'package:kosmate_server/database/database_connection.dart';
import 'package:kosmate_server/routes/tenant_route.dart';
import 'package:kosmate_server/routes/room_route.dart';
import 'package:kosmate_server/services/jwt_service.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:test/test.dart';

void main() {
  late Handler app;

  late String ownerToken;
  late String otherOwnerToken;
  late String tenantToken;
  late String otherTenantToken;

  int? propertyId;
  int? roomId;

  final userIds = <int>[];

  // Helper request API.
  Future<Map<String, dynamic>> request(
    String method,
    String path,
    int expectedStatus,
    String token, {
    Map<String, dynamic>? body,
  }) async {
    final response = await app(
      Request(
        method,
        Uri.parse('http://localhost/api$path'),
        headers: {
          'authorization': 'Bearer $token',
          'content-type': 'application/json',
        },
        body: body == null ? null : jsonEncode(body),
      ),
    );

    final raw = await response.readAsString();

    expect(response.statusCode, expectedStatus, reason: raw);

    return jsonDecode(raw) as Map<String, dynamic>;
  }

  // Helper kode undangan.
  Future<String> createInvitation() async {
    final result = await request(
      'POST',
      '/tenants/invitations',
      201,
      ownerToken,
      body: {'room_id': roomId},
    );

    expect(result['data']['expires_in_hours'], 24);

    return result['data']['code'] as String;
  }

  // Helper bergabung ke kamar.
  Future<void> joinRoom(String code) async {
    await request(
      'POST',
      '/tenants/join',
      201,
      tenantToken,
      body: {'code': code},
    );
  }

  setUpAll(() {
    DatabaseConfig.load();

    final router = Router()
      ..mount('/api/tenants/', TenantRoute().handler)
      ..mount('/api/rooms/', RoomRoute().handler);

    app = router.call;
  });

  // Membuat data dummy baru untuk setiap test.
  setUp(() async {
    userIds.clear();
    propertyId = null;
    roomId = null;

    final suffix = DateTime.now().microsecondsSinceEpoch;
    final connection = await DatabaseConnection.connect();

    try {
      Future<int> createUser(String name, String role) async {
        final result = await connection.execute(
          '''
          INSERT INTO users
            (name, email, password_hash, role)
          VALUES
            (:name, :email, :password, :role)
          ''',
          {
            'name': name,
            'email': '${name}_$suffix@example.test',
            'password': 'not_used_in_jwt_test',
            'role': role,
          },
        );

        final id = result.lastInsertID.toInt();
        userIds.add(id);

        return id;
      }

      final ownerId = await createUser('owner_a', 'pemilik');
      final otherOwnerId = await createUser('owner_b', 'pemilik');
      final tenantId = await createUser('tenant_a', 'penghuni');
      final otherTenantId = await createUser('tenant_b', 'penghuni');

      ownerToken = JwtService.generateToken(
        userId: ownerId,
        email: 'owner_a_$suffix@example.test',
        role: 'pemilik',
      );

      otherOwnerToken = JwtService.generateToken(
        userId: otherOwnerId,
        email: 'owner_b_$suffix@example.test',
        role: 'pemilik',
      );

      tenantToken = JwtService.generateToken(
        userId: tenantId,
        email: 'tenant_a_$suffix@example.test',
        role: 'penghuni',
      );

      otherTenantToken = JwtService.generateToken(
        userId: otherTenantId,
        email: 'tenant_b_$suffix@example.test',
        role: 'penghuni',
      );

      final property = await connection.execute(
        '''
        INSERT INTO properties
          (owner_id, name, address)
        VALUES
          (:owner, :name, :address)
        ''',
        {
          'owner': ownerId,
          'name': 'Kos Tenant Testing',
          'address': 'Jl. Testing',
        },
      );

      propertyId = property.lastInsertID.toInt();

      final room = await connection.execute(
        '''
        INSERT INTO rooms
          (property_id, room_name, room_type,
           price, capacity, status)
        VALUES
          (:property, 'Kamar A1', 'Standard',
           750000, 1, 'tersedia')
        ''',
        {'property': propertyId},
      );

      roomId = room.lastInsertID.toInt();
    } finally {
      await connection.close();
    }
  });

  // Membersihkan hanya data dummy.
  tearDown(() async {
    final connection = await DatabaseConnection.connect();

    try {
      if (roomId != null) {
        await connection.execute(
          'DELETE FROM tenant_invitations WHERE room_id = :id',
          {'id': roomId},
        );

        await connection.execute('DELETE FROM tenants WHERE room_id = :id', {
          'id': roomId,
        });

        await connection.execute('DELETE FROM rooms WHERE id = :id', {
          'id': roomId,
        });
      }

      if (propertyId != null) {
        await connection.execute('DELETE FROM properties WHERE id = :id', {
          'id': propertyId,
        });
      }

      for (final id in userIds) {
        await connection.execute('DELETE FROM users WHERE id = :id', {
          'id': id,
        });
      }
    } finally {
      await connection.close();
    }
  });

  group('Tenant API Testing', () {
    test('TN-01: Membuat kode undangan valid', () async {
      final code = await createInvitation();

      expect(code.length, 22);
      expect(code, matches(RegExp(r'^[A-Za-z0-9_-]{22}$')));
    });

    test('TN-02: Bergabung dan mengambil informasi kos', () async {
      final code = await createInvitation();

      await joinRoom(code);

      final result = await request('GET', '/tenants/me', 200, tenantToken);

      expect(result['data']['property_name'], 'Kos Tenant Testing');

      expect(result['data']['room_name'], 'Kamar A1');
      expect(result['data']['status'], 'aktif');

      final room = await request('GET', '/rooms/$roomId', 200, ownerToken);

      expect(room['data']['status'], 'terisi');
    });

    test('TN-03: Daftar penghuni dan validasi kepemilikan', () async {
      await joinRoom(await createInvitation());

      final result = await request(
        'GET',
        '/tenants/room/$roomId',
        200,
        ownerToken,
      );

      expect(result['data'], hasLength(1));
      expect(result['data'][0]['status'], 'aktif');

      final otherOwner = await request(
        'GET',
        '/tenants/room/$roomId',
        200,
        otherOwnerToken,
      );

      expect(otherOwner['data'], isEmpty);
    });

    test('TN-04: Menolak kode undangan salah', () async {
      await request(
        'POST',
        '/tenants/join',
        400,
        tenantToken,
        body: {'code': 'SALAH'},
      );
    });

    test('TN-05: Menolak kode yang sudah digunakan', () async {
      final code = await createInvitation();

      await joinRoom(code);

      await request(
        'POST',
        '/tenants/join',
        400,
        otherTenantToken,
        body: {'code': code},
      );
    });

    test('TN-06: Menolak kode kedaluwarsa', () async {
      final code = await createInvitation();

      final connection = await DatabaseConnection.connect();

      try {
        await connection.execute(
          '''
          UPDATE tenant_invitations
          SET expires_at =
            DATE_SUB(UTC_TIMESTAMP(), INTERVAL 1 HOUR)
          WHERE room_id = :id
          ''',
          {'id': roomId},
        );
      } finally {
        await connection.close();
      }

      await request(
        'POST',
        '/tenants/join',
        400,
        tenantToken,
        body: {'code': code},
      );
    });

    test('TN-07: Menolak penghuni ketika kamar penuh', () async {
      final firstCode = await createInvitation();
      final secondCode = await createInvitation();

      await joinRoom(firstCode);

      await request(
        'POST',
        '/tenants/join',
        400,
        otherTenantToken,
        body: {'code': secondCode},
      );

      final result = await request(
        'GET',
        '/tenants/room/$roomId',
        200,
        ownerToken,
      );

      expect(result['data'], hasLength(1));
    });

    test('TN-08: Checkout dan perubahan status kamar', () async {
      await joinRoom(await createInvitation());

      final residence = await request('GET', '/tenants/me', 200, tenantToken);

      final tenancyId = residence['data']['id'];

      // Pemilik lain tidak boleh melakukan checkout.
      await request(
        'PUT',
        '/tenants/$tenancyId/checkout',
        400,
        otherOwnerToken,
      );

      await request('PUT', '/tenants/$tenancyId/checkout', 200, ownerToken);

      final result = await request('GET', '/tenants/me', 200, tenantToken);

      expect(result['data'], isNull);

      final room = await request('GET', '/rooms/$roomId', 200, ownerToken);

      expect(room['data']['status'], 'tersedia');

      final history = await request(
        'GET',
        '/tenants/room/$roomId',
        200,
        ownerToken,
      );

      expect(history['data'][0]['status'], 'keluar');
      expect(history['data'][0]['end_date'], isNotNull);
    });
  });
}

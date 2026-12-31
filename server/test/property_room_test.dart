import 'dart:convert';

import 'package:kosmate_server/config/database_config.dart';
import 'package:kosmate_server/database/database_connection.dart';
import 'package:kosmate_server/routes/property_route.dart';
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

  final userIds = <int>[];
  final suffix = DateTime.now().microsecondsSinceEpoch;
  int counter = 0;

  // Helper untuk mengirim request API.
  Future<Map<String, dynamic>> request(
    String method,
    String path,
    int expectedStatus, {
    String? token,
    Map<String, dynamic>? body,
  }) async {
    final response = await app(
      Request(
        method,
        Uri.parse('http://localhost/api$path'),
        headers: {
          'content-type': 'application/json',
          if (token != null) 'authorization': 'Bearer $token',
        },
        body: body == null ? null : jsonEncode(body),
      ),
    );

    final raw = await response.readAsString();

    expect(response.statusCode, expectedStatus, reason: raw);

    return jsonDecode(raw) as Map<String, dynamic>;
  }

  // Membuat properti khusus testing.
  Future<int> createProperty() async {
    final name = 'Kos Test $suffix-${++counter}';

    await request(
      'POST',
      '/properties/',
      201,
      token: ownerToken,
      body: {
        'name': name,
        'address': 'Jl. Testing No. 1',
        'description': 'Properti automated testing',
      },
    );

    final result = await request('GET', '/properties/', 200, token: ownerToken);

    final property = (result['data'] as List).firstWhere(
      (item) => item['name'] == name,
    );

    return int.parse(property['id'].toString());
  }

  // Membuat kamar khusus testing.
  Future<int> createRoom(int propertyId) async {
    final name = 'Kamar Test ${++counter}';

    await request(
      'POST',
      '/rooms/property/$propertyId',
      201,
      token: ownerToken,
      body: {
        'room_name': name,
        'room_type': 'Standard',
        'price': 750000,
        'capacity': 1,
        'status': 'tersedia',
        'description': 'Kamar automated testing',
      },
    );

    final result = await request(
      'GET',
      '/rooms/property/$propertyId',
      200,
      token: ownerToken,
    );

    final room = (result['data'] as List).firstWhere(
      (item) => item['room_name'] == name,
    );

    return int.parse(room['id'].toString());
  }

  // Persiapan sebelum testing.
  setUpAll(() async {
    DatabaseConfig.load();

    final router = Router()
      ..mount('/api/properties/', PropertyRoute().handler)
      ..mount('/api/rooms/', RoomRoute().handler);

    app = router.call;

    final connection = await DatabaseConnection.connect();

    try {
      Future<String> createUser(String label, String role) async {
        final email = '${label}_$suffix@example.test';

        final result = await connection.execute(
          '''
          INSERT INTO users
            (name, email, password_hash, role)
          VALUES
            (:name, :email, :password, :role)
          ''',
          {
            'name': label,
            'email': email,
            'password': 'not_used_in_jwt_test',
            'role': role,
          },
        );

        final id = result.lastInsertID.toInt();
        userIds.add(id);

        return JwtService.generateToken(userId: id, email: email, role: role);
      }

      ownerToken = await createUser('owner_a', 'pemilik');
      otherOwnerToken = await createUser('owner_b', 'pemilik');
      tenantToken = await createUser('tenant', 'penghuni');
    } finally {
      await connection.close();
    }
  });

  // Hapus hanya data yang dibuat saat testing.
  tearDownAll(() async {
    if (userIds.isEmpty) return;

    final connection = await DatabaseConnection.connect();

    try {
      for (final id in userIds) {
        await connection.execute(
          '''
          DELETE r FROM rooms r
          INNER JOIN properties p ON p.id = r.property_id
          WHERE p.owner_id = :id
          ''',
          {'id': id},
        );

        await connection.execute(
          'DELETE FROM properties WHERE owner_id = :id',
          {'id': id},
        );

        await connection.execute('DELETE FROM users WHERE id = :id', {
          'id': id,
        });
      }
    } finally {
      await connection.close();
    }
  });

  group('Property API Testing', () {
    test('PR-01: Membuat dan mengambil detail properti', () async {
      final id = await createProperty();

      final result = await request(
        'GET',
        '/properties/$id',
        200,
        token: ownerToken,
      );

      expect(int.parse(result['data']['id'].toString()), id);
    });

    test('PR-02: Mengedit properti', () async {
      final id = await createProperty();

      await request(
        'PUT',
        '/properties/$id',
        200,
        token: ownerToken,
        body: {
          'name': 'Kos Updated',
          'address': 'Jl. Testing No. 2',
          'description': 'Data diperbarui',
        },
      );

      final result = await request(
        'GET',
        '/properties/$id',
        200,
        token: ownerToken,
      );

      expect(result['data']['name'], 'Kos Updated');
    });

    test('PR-03: Menghapus properti', () async {
      final id = await createProperty();

      await request('DELETE', '/properties/$id', 200, token: ownerToken);

      await request('GET', '/properties/$id', 404, token: ownerToken);
    });

    test('PR-04: Menolak properti dengan nama kosong', () async {
      await request(
        'POST',
        '/properties/',
        400,
        token: ownerToken,
        body: {'name': '', 'address': 'Alamat Testing'},
      );
    });

    test('PR-05: Menolak akses properti pemilik lain', () async {
      final id = await createProperty();

      await request('GET', '/properties/$id', 404, token: otherOwnerToken);

      await request('DELETE', '/properties/$id', 404, token: otherOwnerToken);
    });
  });

  group('Room API Testing', () {
    test('RM-01: Membuat dan mengambil detail kamar', () async {
      final propertyId = await createProperty();
      final roomId = await createRoom(propertyId);

      final result = await request(
        'GET',
        '/rooms/$roomId',
        200,
        token: ownerToken,
      );

      expect(result['data']['status'], 'tersedia');
    });

    test('RM-02: Mengedit kamar', () async {
      final propertyId = await createProperty();
      final roomId = await createRoom(propertyId);

      await request(
        'PUT',
        '/rooms/$roomId',
        200,
        token: ownerToken,
        body: {
          'room_name': 'Kamar Premium',
          'room_type': 'Premium',
          'price': 850000,
          'capacity': 2,
          'status': 'tersedia',
        },
      );

      final result = await request(
        'GET',
        '/rooms/$roomId',
        200,
        token: ownerToken,
      );

      expect(result['data']['room_name'], 'Kamar Premium');

      expect(num.parse(result['data']['price'].toString()), 850000);
    });

    test('RM-03: Menghapus kamar', () async {
      final propertyId = await createProperty();
      final roomId = await createRoom(propertyId);

      await request('DELETE', '/rooms/$roomId', 200, token: ownerToken);

      await request('GET', '/rooms/$roomId', 404, token: ownerToken);
    });

    test('RM-04: Menolak harga kamar negatif', () async {
      final propertyId = await createProperty();

      await request(
        'POST',
        '/rooms/property/$propertyId',
        400,
        token: ownerToken,
        body: {
          'room_name': 'Kamar Invalid',
          'price': -100000,
          'capacity': 1,
          'status': 'tersedia',
        },
      );
    });

    test('RM-05: Menolak akses kamar milik orang lain', () async {
      final propertyId = await createProperty();
      final roomId = await createRoom(propertyId);

      await request('GET', '/rooms/$roomId', 404, token: otherOwnerToken);

      await request('DELETE', '/rooms/$roomId', 404, token: otherOwnerToken);
    });
  });

  group('Authentication & Authorization Testing', () {
    test('ACL-01: Akses tanpa token ditolak', () async {
      await request('GET', '/properties/', 401);
    });

    test('ACL-02: Penghuni tidak dapat mengelola properti', () async {
      await request('GET', '/properties/', 403, token: tenantToken);
    });
  });
}

import 'dart:convert';

import 'package:kosmate_server/config/database_config.dart';
import 'package:kosmate_server/database/database_connection.dart';
import 'package:kosmate_server/routes/bill_route.dart';
import 'package:kosmate_server/routes/payment_route.dart';
import 'package:kosmate_server/services/jwt_service.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:test/test.dart';

void main() {
  late Handler app;
  late String suffix;

  late int ownerAId;
  late int ownerBId;
  late int tenantUserAId;
  late int tenantUserBId;

  late int propertyAId;
  late int propertyBId;
  late int roomAId;
  late int roomBId;
  late int tenantAId;
  late int tenantBId;

  late String ownerAToken;
  late String ownerBToken;
  late String tenantAToken;
  late String tenantBToken;

  int asInt(dynamic value) => int.parse(value.toString());
  num asNum(dynamic value) => num.parse(value.toString());

  Future<(int, Map<String, dynamic>)> request(
    String method,
    String pathAndQuery, {
    String? token,
    Object? body,
  }) async {
    final headers = <String, String>{
      'accept': 'application/json',
      if (body != null) 'content-type': 'application/json',
      if (token != null) 'authorization': 'Bearer $token',
    };

    final req = Request(
      method,
      Uri.parse('http://localhost$pathAndQuery'),
      headers: headers,
      body: body == null
          ? null
          : body is String
          ? body
          : jsonEncode(body),
    );
    final res = await app(req);
    final decoded = jsonDecode(await res.readAsString()) as Map<String, dynamic>;
    return (res.statusCode, decoded);
  }

  Future<int> createBillFor({
    required String token,
    required int propertyId,
    required int roomId,
    required int tenantId,
    required String title,
    String billingPeriod = '2026-01',
    num amount = 750000,
    String dueDate = '2026-01-10',
    String? notes = 'Data uji integrasi',
  }) async {
    final (status, body) = await request(
      'POST',
      '/api/bills/',
      token: token,
      body: {
        'property_id': propertyId,
        'room_id': roomId,
        'tenant_id': tenantId,
        'title': title,
        'billing_period': billingPeriod,
        'amount': amount,
        'due_date': dueDate,
        'notes': ?notes,
      },
    );
    expect(status, 201, reason: 'createBill failed: $body');

    final (listStatus, listBody) = await request(
      'GET',
      '/api/bills/',
      token: token,
    );
    expect(listStatus, 200);
    final items = (listBody['data'] as List).cast<Map<String, dynamic>>();
    final match = items.firstWhere((item) => item['title'] == title);
    return asInt(match['id']);
  }

  Future<int> confirmPaymentAndGetId({
    required String tenantToken,
    required int billId,
    num amountPaid = 750000,
    String paymentMethod = 'transfer_bank',
    String paymentDate = '2026-01-08',
    String? proofImage = 'https://example.test/bukti-uji',
    String? tenantNote = 'Catatan pembayaran uji',
  }) async {
    final (status, body) = await request(
      'POST',
      '/api/payments/confirm',
      token: tenantToken,
      body: {
        'bill_id': billId,
        'amount_paid': amountPaid,
        'payment_method': paymentMethod,
        'payment_date': paymentDate,
        'proof_image': ?proofImage,
        'tenant_note': ?tenantNote,
      },
    );
    expect(status, 201, reason: 'confirmPayment failed: $body');

    final (detailStatus, detailBody) = await request(
      'GET',
      '/api/bills/$billId',
      token: tenantToken,
    );
    expect(detailStatus, 200);
    final data = detailBody['data'] as Map<String, dynamic>;
    final lastPayment = data['last_payment'] as Map<String, dynamic>;
    return asInt(lastPayment['id']);
  }

  setUpAll(() async {
    DatabaseConfig.load();

    final router = Router()
      ..mount('/api/bills/', BillRoute().handler)
      ..mount('/api/payments/', PaymentRoute().handler);
    app = router.call;

    suffix = 'bp_test_${DateTime.now().microsecondsSinceEpoch}';
    final connection = await DatabaseConnection.connect();

    try {
      Future<int> insertUser(String label, String role) async {
        final result = await connection.execute(
          '''
          INSERT INTO users (name, email, phone, password_hash, role)
          VALUES (:name, :email, :phone, :password_hash, :role)
          ''',
          {
            'name': '$label $suffix',
            'email': '${label.toLowerCase()}_$suffix@example.test',
            'phone': '08000000000',
            'password_hash': 'not_used_in_jwt_test',
            'role': role,
          },
        );
        return result.lastInsertID.toInt();
      }

      ownerAId = await insertUser('ownerA', 'pemilik');
      ownerBId = await insertUser('ownerB', 'pemilik');
      tenantUserAId = await insertUser('tenantA', 'penghuni');
      tenantUserBId = await insertUser('tenantB', 'penghuni');

      Future<int> insertProperty(int ownerId, String name) async {
        final result = await connection.execute(
          '''
          INSERT INTO properties (owner_id, name, address, description)
          VALUES (:owner_id, :name, :address, :description)
          ''',
          {
            'owner_id': ownerId,
            'name': '$name $suffix',
            'address': 'Jl. Uji Integrasi',
            'description': 'Properti khusus uji otomatis',
          },
        );
        return result.lastInsertID.toInt();
      }

      propertyAId = await insertProperty(ownerAId, 'PropA');
      propertyBId = await insertProperty(ownerBId, 'PropB');

      Future<int> insertRoom(int propertyId, String roomName) async {
        final result = await connection.execute(
          '''
          INSERT INTO rooms (property_id, room_name, room_type, price, capacity, status)
          VALUES (:property_id, :room_name, 'Standard', 750000, 1, 'terisi')
          ''',
          {'property_id': propertyId, 'room_name': roomName},
        );
        return result.lastInsertID.toInt();
      }

      roomAId = await insertRoom(propertyAId, 'A1');
      roomBId = await insertRoom(propertyBId, 'B1');

      Future<int> insertTenant(int userId, int roomId) async {
        final result = await connection.execute(
          '''
          INSERT INTO tenants (user_id, room_id, start_date, status)
          VALUES (:user_id, :room_id, '2026-01-01', 'aktif')
          ''',
          {'user_id': userId, 'room_id': roomId},
        );
        return result.lastInsertID.toInt();
      }

      tenantAId = await insertTenant(tenantUserAId, roomAId);
      tenantBId = await insertTenant(tenantUserBId, roomBId);

      ownerAToken = JwtService.generateToken(
        userId: ownerAId,
        email: 'ownera_$suffix@example.test',
        role: 'pemilik',
      );
      ownerBToken = JwtService.generateToken(
        userId: ownerBId,
        email: 'ownerb_$suffix@example.test',
        role: 'pemilik',
      );
      tenantAToken = JwtService.generateToken(
        userId: tenantUserAId,
        email: 'tenanta_$suffix@example.test',
        role: 'penghuni',
      );
      tenantBToken = JwtService.generateToken(
        userId: tenantUserBId,
        email: 'tenantb_$suffix@example.test',
        role: 'penghuni',
      );
    } finally {
      await connection.close();
    }
  });

  tearDownAll(() async {
    final connection = await DatabaseConnection.connect();
    try {
      await connection.execute(
        'DELETE FROM payments WHERE owner_id IN (:a, :b)',
        {'a': ownerAId, 'b': ownerBId},
      );
      await connection.execute(
        'DELETE FROM bills WHERE owner_id IN (:a, :b)',
        {'a': ownerAId, 'b': ownerBId},
      );
      await connection.execute(
        'DELETE FROM tenants WHERE id IN (:a, :b)',
        {'a': tenantAId, 'b': tenantBId},
      );
      await connection.execute(
        'DELETE FROM rooms WHERE id IN (:a, :b)',
        {'a': roomAId, 'b': roomBId},
      );
      await connection.execute(
        'DELETE FROM properties WHERE id IN (:a, :b)',
        {'a': propertyAId, 'b': propertyBId},
      );
      await connection.execute(
        'DELETE FROM users WHERE id IN (:oa, :ob, :ta, :tb)',
        {
          'oa': ownerAId,
          'ob': ownerBId,
          'ta': tenantUserAId,
          'tb': tenantUserBId,
        },
      );
    } finally {
      await connection.close();
    }
  });

  group('Pemilik - Tagihan (BP-OWN)', () {
    test('BP-OWN-01: membuat tagihan valid berstatus unpaid', () async {
      final billId = await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: 'BP-OWN-01 $suffix',
        billingPeriod: '2026-01',
        amount: 750000,
        dueDate: '2026-01-10',
      );

      final (status, body) = await request(
        'GET',
        '/api/bills/$billId',
        token: ownerAToken,
      );
      expect(status, 200);
      final data = body['data'] as Map<String, dynamic>;
      expect(asInt(data['owner_id']), ownerAId);
      expect(asInt(data['property_id']), propertyAId);
      expect(asInt(data['room_id']), roomAId);
      expect(asInt(data['tenant_id']), tenantAId);
      expect(data['status'], 'unpaid');
      expect(asNum(data['amount']), 750000);
    });

    test('BP-OWN-02: field wajib kosong, periode, atau tanggal invalid -> 400', () async {
      final invalidBodies = [
        {
          'property_id': propertyAId,
          'room_id': roomAId,
          'tenant_id': tenantAId,
          'billing_period': '2026-01',
          'amount': 750000,
          'due_date': '2026-01-10',
        },
        {
          'property_id': propertyAId,
          'room_id': roomAId,
          'tenant_id': tenantAId,
          'title': 'Periode salah',
          'billing_period': '2026-13',
          'amount': 750000,
          'due_date': '2026-01-10',
        },
        {
          'property_id': propertyAId,
          'room_id': roomAId,
          'tenant_id': tenantAId,
          'title': 'Tanggal salah',
          'billing_period': '2026-02',
          'amount': 750000,
          'due_date': '2026-02-30',
        },
      ];

      for (final body in invalidBodies) {
        final (status, _) = await request(
          'POST',
          '/api/bills/',
          token: ownerAToken,
          body: body,
        );
        expect(status, 400);
      }
    });

    test('BP-OWN-03: nominal nol atau negatif -> 400', () async {
      for (final amount in [0, -1]) {
        final (status, _) = await request(
          'POST',
          '/api/bills/',
          token: ownerAToken,
          body: {
            'property_id': propertyAId,
            'room_id': roomAId,
            'tenant_id': tenantAId,
            'title': 'BP-OWN-03 $amount',
            'billing_period': '2026-01',
            'amount': amount,
            'due_date': '2026-01-10',
          },
        );
        expect(status, 400);
      }
    });

    test('BP-OWN-04: periode tagihan duplikat diterima (tanpa unique constraint)', () async {
      final firstTitle = 'BP-OWN-04-A $suffix';
      final secondTitle = 'BP-OWN-04-B $suffix';
      await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: firstTitle,
        billingPeriod: '2026-03',
      );
      await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: secondTitle,
        billingPeriod: '2026-03',
      );

      final (status, body) = await request(
        'GET',
        '/api/bills/?billing_period=2026-03',
        token: ownerAToken,
      );
      expect(status, 200);
      final titles = (body['data'] as List)
          .map((item) => (item as Map<String, dynamic>)['title'])
          .toList();
      expect(titles, containsAll([firstTitle, secondTitle]));
    });

    test('BP-OWN-05: daftar tagihan hanya berisi tagihan milik Pemilik A', () async {
      final billA = await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: 'BP-OWN-05-A $suffix',
      );
      final billB = await createBillFor(
        token: ownerBToken,
        propertyId: propertyBId,
        roomId: roomBId,
        tenantId: tenantBId,
        title: 'BP-OWN-05-B $suffix',
      );

      final (status, body) = await request(
        'GET',
        '/api/bills/',
        token: ownerAToken,
      );
      expect(status, 200);
      final items = (body['data'] as List).cast<Map<String, dynamic>>();
      final ids = items.map((item) => asInt(item['id'])).toList();
      expect(ids, contains(billA));
      expect(ids, isNot(contains(billB)));
      expect(items.every((item) => asInt(item['owner_id']) == ownerAId), isTrue);
    });

    test('BP-OWN-06: detail tagihan memuat last_payment atau null', () async {
      final billId = await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: 'BP-OWN-06 $suffix',
      );

      final (beforeStatus, beforeBody) = await request(
        'GET',
        '/api/bills/$billId',
        token: ownerAToken,
      );
      expect(beforeStatus, 200);
      expect((beforeBody['data'] as Map<String, dynamic>)['last_payment'], isNull);

      final paymentId = await confirmPaymentAndGetId(
        tenantToken: tenantAToken,
        billId: billId,
      );

      final (afterStatus, afterBody) = await request(
        'GET',
        '/api/bills/$billId',
        token: ownerAToken,
      );
      expect(afterStatus, 200);
      final lastPayment =
          (afterBody['data'] as Map<String, dynamic>)['last_payment']
              as Map<String, dynamic>;
      expect(asInt(lastPayment['id']), paymentId);
    });

    test('BP-OWN-07: filter billing_period valid -> 200, invalid -> 400', () async {
      await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: 'BP-OWN-07 $suffix',
        billingPeriod: '2026-04',
      );

      final (okStatus, okBody) = await request(
        'GET',
        '/api/bills/?billing_period=2026-04',
        token: ownerAToken,
      );
      expect(okStatus, 200);
      final items = (okBody['data'] as List).cast<Map<String, dynamic>>();
      expect(items, isNotEmpty);
      expect(items.every((item) => item['billing_period'] == '2026-04'), isTrue);

      final (badStatus, _) = await request(
        'GET',
        '/api/bills/?billing_period=2026-99',
        token: ownerAToken,
      );
      expect(badStatus, 400);
    });

    test('BP-OWN-08: mengubah tagihan unpaid berhasil -> 200', () async {
      final billId = await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: 'BP-OWN-08 $suffix',
        amount: 750000,
      );

      final (status, _) = await request(
        'PUT',
        '/api/bills/$billId',
        token: ownerAToken,
        body: {
          'property_id': propertyAId,
          'room_id': roomAId,
          'tenant_id': tenantAId,
          'title': 'BP-OWN-08-Updated $suffix',
          'billing_period': '2026-05',
          'amount': 800000,
          'due_date': '2026-05-15',
          'notes': 'Sudah diubah',
        },
      );
      expect(status, 200);

      final (_, detail) = await request(
        'GET',
        '/api/bills/$billId',
        token: ownerAToken,
      );
      final data = detail['data'] as Map<String, dynamic>;
      expect(data['title'], 'BP-OWN-08-Updated $suffix');
      expect(data['billing_period'], '2026-05');
      expect(asNum(data['amount']), 800000);
      expect(data['notes'], 'Sudah diubah');
    });

    test('BP-OWN-09: mengubah tagihan non-unpaid ditolak -> 409', () async {
      final billId = await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: 'BP-OWN-09 $suffix',
      );
      await confirmPaymentAndGetId(tenantToken: tenantAToken, billId: billId);

      final (status, _) = await request(
        'PUT',
        '/api/bills/$billId',
        token: ownerAToken,
        body: {
          'property_id': propertyAId,
          'room_id': roomAId,
          'tenant_id': tenantAId,
          'title': 'BP-OWN-09-Edit $suffix',
          'billing_period': '2026-01',
          'amount': 900000,
          'due_date': '2026-01-10',
        },
      );
      expect(status, 409);
    });

    test('BP-OWN-10: menghapus tagihan unpaid berhasil -> 200', () async {
      final billId = await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: 'BP-OWN-10 $suffix',
      );

      final (delStatus, _) = await request(
        'DELETE',
        '/api/bills/$billId',
        token: ownerAToken,
      );
      expect(delStatus, 200);

      final (getStatus, _) = await request(
        'GET',
        '/api/bills/$billId',
        token: ownerAToken,
      );
      expect(getStatus, 404);
    });

    test('BP-OWN-11: menghapus tagihan non-unpaid ditolak -> 409', () async {
      final billId = await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: 'BP-OWN-11 $suffix',
      );
      await confirmPaymentAndGetId(tenantToken: tenantAToken, billId: billId);

      final (delStatus, _) = await request(
        'DELETE',
        '/api/bills/$billId',
        token: ownerAToken,
      );
      expect(delStatus, 409);

      final (getStatus, _) = await request(
        'GET',
        '/api/bills/$billId',
        token: ownerAToken,
      );
      expect(getStatus, 200);
    });
  });

  group('Penghuni - Tagihan & Pembayaran (BP-TEN)', () {
    test('BP-TEN-01: daftar tagihan penghuni A hanya miliknya sendiri', () async {
      final billA = await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: 'BP-TEN-01-A $suffix',
      );
      final billB = await createBillFor(
        token: ownerBToken,
        propertyId: propertyBId,
        roomId: roomBId,
        tenantId: tenantBId,
        title: 'BP-TEN-01-B $suffix',
      );

      final (status, body) = await request(
        'GET',
        '/api/bills/',
        token: tenantAToken,
      );
      expect(status, 200);
      final items = (body['data'] as List).cast<Map<String, dynamic>>();
      final ids = items.map((item) => asInt(item['id'])).toList();
      expect(ids, contains(billA));
      expect(ids, isNot(contains(billB)));
      expect(items.every((item) => asInt(item['tenant_id']) == tenantAId), isTrue);
    });

    test('BP-TEN-02: detail tagihan penghuni A menampilkan detail dan last_payment', () async {
      final billId = await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: 'BP-TEN-02 $suffix',
      );
      final paymentId = await confirmPaymentAndGetId(
        tenantToken: tenantAToken,
        billId: billId,
      );

      final (status, body) = await request(
        'GET',
        '/api/bills/$billId',
        token: tenantAToken,
      );
      expect(status, 200);
      final data = body['data'] as Map<String, dynamic>;
      expect(asInt(data['id']), billId);
      expect(asInt((data['last_payment'] as Map<String, dynamic>)['id']), paymentId);
    });

    test('BP-TEN-03: konfirmasi pembayaran dengan bukti -> 201 pending_verification', () async {
      final billId = await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: 'BP-TEN-03 $suffix',
      );
      await confirmPaymentAndGetId(
        tenantToken: tenantAToken,
        billId: billId,
        proofImage: 'https://example.test/proof-bp-ten-03',
      );

      final (_, detail) = await request(
        'GET',
        '/api/bills/$billId',
        token: tenantAToken,
      );
      final data = detail['data'] as Map<String, dynamic>;
      expect(data['status'], 'pending_verification');
      final lastPayment = data['last_payment'] as Map<String, dynamic>;
      expect(lastPayment['proof_url'], 'https://example.test/proof-bp-ten-03');
      expect(lastPayment['verification_status'], 'pending');
    });

    test('BP-TEN-04: konfirmasi pembayaran tanpa bukti -> 201', () async {
      final billId = await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: 'BP-TEN-04 $suffix',
      );
      await confirmPaymentAndGetId(
        tenantToken: tenantAToken,
        billId: billId,
        paymentMethod: 'cash',
        proofImage: null,
      );

      final (_, detail) = await request(
        'GET',
        '/api/bills/$billId',
        token: tenantAToken,
      );
      final data = detail['data'] as Map<String, dynamic>;
      expect(data['status'], 'pending_verification');
      final lastPayment = data['last_payment'] as Map<String, dynamic>;
      expect(lastPayment['proof_url'], isNull);
    });

    test('BP-TEN-05: nominal berbeda dari tagihan -> 400 dan status tetap unpaid', () async {
      final billId = await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: 'BP-TEN-05 $suffix',
        amount: 750000,
      );

      final (status, _) = await request(
        'POST',
        '/api/payments/confirm',
        token: tenantAToken,
        body: {
          'bill_id': billId,
          'amount_paid': 700000,
          'payment_method': 'transfer_bank',
          'payment_date': '2026-01-08',
        },
      );
      expect(status, 400);

      final (_, detail) = await request(
        'GET',
        '/api/bills/$billId',
        token: tenantAToken,
      );
      final data = detail['data'] as Map<String, dynamic>;
      expect(data['status'], 'unpaid');
      expect(data['last_payment'], isNull);
    });

    test('BP-TEN-06: tanggal atau metode pembayaran invalid -> 400', () async {
      final billId = await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: 'BP-TEN-06 $suffix',
      );

      final (badDateStatus, _) = await request(
        'POST',
        '/api/payments/confirm',
        token: tenantAToken,
        body: {
          'bill_id': billId,
          'amount_paid': 750000,
          'payment_method': 'transfer_bank',
          'payment_date': '2026-02-31',
        },
      );
      expect(badDateStatus, 400);

      final (badMethodStatus, _) = await request(
        'POST',
        '/api/payments/confirm',
        token: tenantAToken,
        body: {
          'bill_id': billId,
          'amount_paid': 750000,
          'payment_method': 'crypto',
          'payment_date': '2026-01-08',
        },
      );
      expect(badMethodStatus, 400);
    });
  });

  group('Alur Status & Verifikasi (BP-FLOW)', () {
    test('BP-FLOW-01: transisi unpaid -> pending_verification', () async {
      final billId = await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: 'BP-FLOW-01 $suffix',
      );

      final (_, initialDetail) = await request(
        'GET',
        '/api/bills/$billId',
        token: ownerAToken,
      );
      expect((initialDetail['data'] as Map<String, dynamic>)['status'], 'unpaid');

      await confirmPaymentAndGetId(tenantToken: tenantAToken, billId: billId);

      final (_, afterDetail) = await request(
        'GET',
        '/api/bills/$billId',
        token: ownerAToken,
      );
      final data = afterDetail['data'] as Map<String, dynamic>;
      expect(data['status'], 'pending_verification');
      expect((data['last_payment'] as Map<String, dynamic>)['verification_status'], 'pending');
    });

    test('BP-FLOW-02: pemilik menyetujui pembayaran -> approved & paid', () async {
      final billId = await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: 'BP-FLOW-02 $suffix',
      );
      final paymentId = await confirmPaymentAndGetId(
        tenantToken: tenantAToken,
        billId: billId,
      );

      final (pendingStatus, pendingBody) = await request(
        'GET',
        '/api/payments/history?verification_status=pending',
        token: ownerAToken,
      );
      expect(pendingStatus, 200);
      expect(
        (pendingBody['data'] as List)
            .any((item) => asInt((item as Map<String, dynamic>)['id']) == paymentId),
        isTrue,
      );

      final (verifyStatus, _) = await request(
        'PATCH',
        '/api/payments/$paymentId/verify',
        token: ownerAToken,
        body: {'action': 'approve'},
      );
      expect(verifyStatus, 200);

      final (_, detail) = await request(
        'GET',
        '/api/bills/$billId',
        token: ownerAToken,
      );
      final data = detail['data'] as Map<String, dynamic>;
      expect(data['status'], 'paid');
      expect((data['last_payment'] as Map<String, dynamic>)['verification_status'], 'approved');
    });

    test('BP-FLOW-03 & BP-FLOW-04: tolak dengan alasan lalu kirim ulang', () async {
      final billId = await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: 'BP-FLOW-03-04 $suffix',
      );
      final firstPaymentId = await confirmPaymentAndGetId(
        tenantToken: tenantAToken,
        billId: billId,
      );

      final (rejectStatus, _) = await request(
        'PATCH',
        '/api/payments/$firstPaymentId/verify',
        token: ownerAToken,
        body: {'action': 'reject', 'rejection_reason': 'Bukti tidak terbaca'},
      );
      expect(rejectStatus, 200);

      final (_, rejectedDetail) = await request(
        'GET',
        '/api/bills/$billId',
        token: ownerAToken,
      );
      final rejectedData = rejectedDetail['data'] as Map<String, dynamic>;
      expect(rejectedData['status'], 'rejected');
      final rejectedPayment =
          rejectedData['last_payment'] as Map<String, dynamic>;
      expect(rejectedPayment['verification_status'], 'rejected');
      expect(rejectedPayment['rejection_reason'], 'Bukti tidak terbaca');

      // BP-FLOW-04: kirim ulang pembayaran valid setelah ditolak.
      final secondPaymentId = await confirmPaymentAndGetId(
        tenantToken: tenantAToken,
        billId: billId,
        proofImage: 'https://example.test/bukti-ulang',
      );
      expect(secondPaymentId, isNot(firstPaymentId));

      final (_, resubmittedDetail) = await request(
        'GET',
        '/api/bills/$billId',
        token: ownerAToken,
      );
      final resubmittedData = resubmittedDetail['data'] as Map<String, dynamic>;
      expect(resubmittedData['status'], 'pending_verification');
      expect(
        (resubmittedData['last_payment'] as Map<String, dynamic>)['verification_status'],
        'pending',
      );
    });

    test('BP-FLOW-05: menolak tanpa alasan -> 400 dan tetap pending', () async {
      final billId = await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: 'BP-FLOW-05 $suffix',
      );
      final paymentId = await confirmPaymentAndGetId(
        tenantToken: tenantAToken,
        billId: billId,
      );

      final (status, _) = await request(
        'PATCH',
        '/api/payments/$paymentId/verify',
        token: ownerAToken,
        body: {'action': 'reject'},
      );
      expect(status, 400);

      final (_, detail) = await request(
        'GET',
        '/api/bills/$billId',
        token: ownerAToken,
      );
      final data = detail['data'] as Map<String, dynamic>;
      expect(data['status'], 'pending_verification');
      expect((data['last_payment'] as Map<String, dynamic>)['verification_status'], 'pending');
    });
  });

  group('Riwayat & Filter (BP-HIST)', () {
    test('BP-HIST-01, BP-HIST-02, BP-HIST-03: filter periode & pending', () async {
      final billId = await createBillFor(
        token: ownerAToken,
        propertyId: propertyAId,
        roomId: roomAId,
        tenantId: tenantAId,
        title: 'BP-HIST $suffix',
        billingPeriod: '2026-06',
      );
      final paymentId = await confirmPaymentAndGetId(
        tenantToken: tenantAToken,
        billId: billId,
        paymentDate: '2026-06-05',
      );

      // BP-HIST-01: filter tagihan menurut periode
      final (billListStatus, billListBody) = await request(
        'GET',
        '/api/bills/?billing_period=2026-06',
        token: ownerAToken,
      );
      expect(billListStatus, 200);
      final bills = (billListBody['data'] as List).cast<Map<String, dynamic>>();
      expect(bills.any((item) => asInt(item['id']) == billId), isTrue);
      expect(bills.every((item) => item['billing_period'] == '2026-06'), isTrue);

      // BP-HIST-02: filter riwayat pembayaran menurut periode (owner & tenant)
      for (final token in [ownerAToken, tenantAToken]) {
        final (histStatus, histBody) = await request(
          'GET',
          '/api/payments/history?billing_period=2026-06',
          token: token,
        );
        expect(histStatus, 200);
        final payments = (histBody['data'] as List).cast<Map<String, dynamic>>();
        expect(payments.any((item) => asInt(item['id']) == paymentId), isTrue);
        expect(
          payments.every((item) => item['billing_period'] == '2026-06'),
          isTrue,
        );
      }

      // BP-HIST-03: daftar pembayaran pending untuk Pemilik A
      final (pendingStatus, pendingBody) = await request(
        'GET',
        '/api/payments/history?verification_status=pending',
        token: ownerAToken,
      );
      expect(pendingStatus, 200);
      final pending = (pendingBody['data'] as List).cast<Map<String, dynamic>>();
      expect(pending.any((item) => asInt(item['id']) == paymentId), isTrue);
      expect(
        pending.every(
          (item) =>
              item['verification_status'] == 'pending' &&
              asInt(item['owner_id']) == ownerAId,
        ),
        isTrue,
      );
    });
  });

  group('Hak Akses & Otorisasi (BP-ACL)', () {
    late int billBId;
    late int paymentBId;

    setUpAll(() async {
      billBId = await createBillFor(
        token: ownerBToken,
        propertyId: propertyBId,
        roomId: roomBId,
        tenantId: tenantBId,
        title: 'BP-ACL-B $suffix',
      );
      paymentBId = await confirmPaymentAndGetId(
        tenantToken: tenantBToken,
        billId: billBId,
      );
    });

    test('BP-ACL-01: penghuni mencoba membuat tagihan -> 403', () async {
      final (status, _) = await request(
        'POST',
        '/api/bills/',
        token: tenantAToken,
        body: {
          'property_id': propertyAId,
          'room_id': roomAId,
          'tenant_id': tenantAId,
          'title': 'Ditolak',
          'billing_period': '2026-07',
          'amount': 750000,
          'due_date': '2026-07-10',
        },
      );
      expect(status, 403);
    });

    test('BP-ACL-02: penghuni mencoba verifikasi pembayaran -> 403', () async {
      final (status, _) = await request(
        'PATCH',
        '/api/payments/$paymentBId/verify',
        token: tenantAToken,
        body: {'action': 'approve'},
      );
      expect(status, 403);
    });

    test('BP-ACL-03: pemilik mencoba konfirmasi pembayaran -> 403', () async {
      final (status, _) = await request(
        'POST',
        '/api/payments/confirm',
        token: ownerAToken,
        body: {
          'bill_id': billBId,
          'amount_paid': 750000,
          'payment_method': 'transfer_bank',
          'payment_date': '2026-01-08',
        },
      );
      expect(status, 403);
    });

    test('BP-ACL-04: Pemilik A melihat daftar/detail tagihan B -> tidak bocor / 404', () async {
      final (listStatus, listBody) = await request(
        'GET',
        '/api/bills/',
        token: ownerAToken,
      );
      expect(listStatus, 200);
      final ids = (listBody['data'] as List)
          .map((item) => asInt((item as Map<String, dynamic>)['id']))
          .toList();
      expect(ids, isNot(contains(billBId)));

      final (detailStatus, _) = await request(
        'GET',
        '/api/bills/$billBId',
        token: ownerAToken,
      );
      expect(detailStatus, 404);
    });

    test('BP-ACL-05: Pemilik A mengubah/menghapus tagihan B -> 404', () async {
      final (putStatus, _) = await request(
        'PUT',
        '/api/bills/$billBId',
        token: ownerAToken,
        body: {
          'property_id': propertyBId,
          'room_id': roomBId,
          'tenant_id': tenantBId,
          'title': 'Coba ubah',
          'billing_period': '2026-01',
          'amount': 100,
          'due_date': '2026-01-10',
        },
      );
      expect(putStatus, 404);

      final (delStatus, _) = await request(
        'DELETE',
        '/api/bills/$billBId',
        token: ownerAToken,
      );
      expect(delStatus, 404);
    });

    test('BP-ACL-06: Pemilik A memverifikasi pembayaran B -> 404', () async {
      final (status, _) = await request(
        'PATCH',
        '/api/payments/$paymentBId/verify',
        token: ownerAToken,
        body: {'action': 'approve'},
      );
      expect(status, 404);
    });

    test('BP-ACL-07: Penghuni A melihat/membayar tagihan Penghuni B -> 404', () async {
      final (detailStatus, _) = await request(
        'GET',
        '/api/bills/$billBId',
        token: tenantAToken,
      );
      expect(detailStatus, 404);

      final (payStatus, _) = await request(
        'POST',
        '/api/payments/confirm',
        token: tenantAToken,
        body: {
          'bill_id': billBId,
          'amount_paid': 750000,
          'payment_method': 'transfer_bank',
          'payment_date': '2026-01-08',
        },
      );
      expect(payStatus, 404);
    });

    test('BP-ACL-08: request tanpa token -> 401', () async {
      final (billsStatus, _) = await request('GET', '/api/bills/');
      final (histStatus, _) = await request('GET', '/api/payments/history');
      expect(billsStatus, 401);
      expect(histStatus, 401);
    });
  });
}

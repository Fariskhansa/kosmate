import 'dart:convert';

import 'package:kosmate_server/controllers/complaint_controller.dart';
import 'package:kosmate_server/database/complaint_repository.dart';
import 'package:kosmate_server/routes/complaint_route.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

const tenantId = 1;
const otherTenantId = 2;
const ownerId = 10;
const otherOwnerId = 11;

// Pengganti database: pengaduan disimpan di memori.
class FakeComplaintRepository extends ComplaintRepository {
  final List<Map<String, dynamic>> complaints = [];
  bool hasRoom = true;
  bool changedByOthers = false;

  bool _canAccess(Map<String, dynamic> item, int userId, bool isOwner) =>
      item[isOwner ? 'owner_id' : 'user_id'] == userId;

  @override
  Future<int?> createComplaint({
    required int userId,
    required String title,
    required String description,
  }) async {
    if (!hasRoom) return null;

    final id = complaints.length + 1;
    complaints.add({
      'id': id,
      'user_id': userId,
      'owner_id': ownerId,
      'title': title,
      'description': description,
      'status': 'menunggu',
      'response': null,
    });
    return id;
  }

  @override
  Future<List<Map<String, dynamic>>> getComplaints({
    required int userId,
    required bool isOwner,
    String? status,
  }) async => complaints
      .where((item) => _canAccess(item, userId, isOwner))
      .where((item) => status == null || item['status'] == status)
      .toList();

  @override
  Future<Map<String, dynamic>?> getComplaintById({
    required int complaintId,
    required int userId,
    required bool isOwner,
  }) async => complaints
      .where((item) => item['id'] == complaintId)
      .where((item) => _canAccess(item, userId, isOwner))
      .firstOrNull;

  @override
  Future<bool> updateStatus({
    required int complaintId,
    required int ownerId,
    required String currentStatus,
    required String newStatus,
    String? response,
  }) async {
    if (changedByOthers) return false;

    final item = complaints.firstWhere((item) => item['id'] == complaintId);
    item['status'] = newStatus;
    item['response'] = response ?? item['response'];
    return true;
  }
}

void main() {
  late FakeComplaintRepository repository;
  late ComplaintRoute route;

  setUp(() {
    repository = FakeComplaintRepository();
    route = ComplaintRoute(
      controller: ComplaintController(repository: repository),
    );
  });

  Future<(int, Map<String, dynamic>)> send(
    String method,
    String path, {
    int userId = tenantId,
    String role = 'penghuni',
    Object? body,
  }) async {
    final response = await route.routes(
      Request(
        method,
        Uri.parse('http://localhost$path'),
        body: body is String ? body : jsonEncode(body),
        context: {'userId': userId, 'role': role},
      ),
    );
    final decoded = jsonDecode(await response.readAsString());
    return (response.statusCode, decoded as Map<String, dynamic>);
  }

  Future<(int, Map<String, dynamic>)> create() => send(
    'POST',
    '/',
    body: {'title': 'AC rusak', 'description': 'AC tidak dingin'},
  );

  Future<(int, Map<String, dynamic>)> setStatus(
    String status, {
    String? response,
    int userId = ownerId,
  }) => send(
    'PUT',
    '/1/status',
    userId: userId,
    role: 'pemilik',
    body: {'status': status, 'response': response},
  );

  group('hak akses', () {
    test('permintaan tanpa token ditolak', () async {
      final response = await route.handler(
        Request('GET', Uri.parse('http://localhost/')),
      );
      expect(response.statusCode, 401);
    });

    test('pemilik tidak dapat mengirim pengaduan', () async {
      final (status, _) = await send(
        'POST',
        '/',
        userId: ownerId,
        role: 'pemilik',
        body: {'title': 'a', 'description': 'b'},
      );
      expect(status, 403);
      expect(repository.complaints, isEmpty);
    });

    test('penghuni tidak dapat mengubah status', () async {
      await create();
      final (status, _) = await send(
        'PUT',
        '/1/status',
        body: {'status': 'selesai'},
      );
      expect(status, 403);
      expect(repository.complaints.single['status'], 'menunggu');
    });

    test('pengguna lain tidak dapat melihat atau mengubah', () async {
      await create();

      final (tenantStatus, _) = await send('GET', '/1', userId: otherTenantId);
      final (ownerStatus, _) = await setStatus('selesai', userId: otherOwnerId);
      final (_, list) = await send('GET', '/', userId: otherTenantId);

      expect(tenantStatus, 404);
      expect(ownerStatus, 404);
      expect(list['data'], isEmpty);
    });
  });

  group('mengirim pengaduan', () {
    test('berhasil dengan status awal menunggu', () async {
      final (status, body) = await create();
      expect(status, 201);
      expect(body['data'], {'id': 1, 'status': 'menunggu'});
    });

    test('data tidak valid ditolak', () async {
      final invalidBodies = <Object>[
        {'title': '  ', 'description': 'isi'},
        {'title': 'judul'},
        {'title': 'a' * 151, 'description': 'isi'},
        {'title': 'judul', 'description': 'a' * 2001},
        'bukan json',
        [1, 2],
      ];

      for (final body in invalidBodies) {
        final (status, _) = await send('POST', '/', body: body);
        expect(status, 400, reason: '$body');
      }
      expect(repository.complaints, isEmpty);
    });

    test('penghuni tanpa kamar ditolak', () async {
      repository.hasRoom = false;
      final (status, body) = await create();
      expect(status, 400);
      expect(body['message'], 'Kamu belum terhubung dengan kamar kos');
    });
  });

  group('riwayat pengaduan', () {
    test('dapat difilter berdasarkan status', () async {
      await create();
      final (_, waiting) = await send('GET', '/?status=menunggu');
      final (_, done) = await send('GET', '/?status=selesai');
      final (invalid, _) = await send('GET', '/?status=asal');

      expect(waiting['data'], hasLength(1));
      expect(done['data'], isEmpty);
      expect(invalid, 400);
    });

    test('ID tidak valid atau tidak ada ditolak', () async {
      expect((await send('GET', '/abc')).$1, 400);
      expect((await send('GET', '/99')).$1, 404);
    });
  });

  group('memperbarui status', () {
    setUp(create);

    test('menunggu ke diproses lalu selesai', () async {
      expect((await setStatus('diproses', response: 'Dicek')).$1, 200);
      expect((await setStatus('selesai')).$1, 200);
      expect(repository.complaints.single['status'], 'selesai');
      expect(repository.complaints.single['response'], 'Dicek');
    });

    test('pengaduan yang sudah selesai tidak dapat dibuka lagi', () async {
      await setStatus('selesai');
      expect((await setStatus('diproses')).$1, 409);
    });

    test('penolakan wajib disertai alasan', () async {
      expect((await setStatus('ditolak')).$1, 400);
      expect((await setStatus('ditolak', response: 'Duplikat')).$1, 200);
    });

    test('status tidak dikenal ditolak', () async {
      expect((await setStatus('asal')).$1, 400);
    });

    test('perubahan bersamaan menghasilkan konflik', () async {
      repository.changedByOthers = true;
      expect((await setStatus('selesai')).$1, 409);
    });
  });
}

import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../database/tenant_repository.dart';

class TenantController {
  final TenantRepository _tenantRepository = TenantRepository();

  // Membuat response JSON.
  Response _json(int status, Map<String, dynamic> body) {
    return Response(
      status,
      body: jsonEncode(body),
      headers: {'content-type': 'application/json'},
    );
  }

  // Mengubah nilai ID menjadi integer.
  int _parseId(dynamic value) {
    final id = int.tryParse(value.toString());

    if (id == null || id <= 0) {
      throw const FormatException('ID tidak valid');
    }

    return id;
  }

  // Membaca request body JSON.
  Future<Map<String, dynamic>> _readBody(Request request) async {
    final body = jsonDecode(await request.readAsString());

    if (body is! Map<String, dynamic>) {
      throw const FormatException('Format data tidak valid');
    }

    return body;
  }

  // Penanganan error terpusat.
  Future<Response> _handle(Future<Response> Function() action) async {
    try {
      return await action();
    } on TenantException catch (e) {
      return _json(400, {'message': e.message});
    } on FormatException {
      return _json(400, {'message': 'Data atau format request tidak valid'});
    } catch (e) {
      print('Tenant API error: ${e.runtimeType}');

      return _json(500, {'message': 'Terjadi kesalahan pada server'});
    }
  }

  // POST /api/tenants/invitations
  Future<Response> createInvitation(Request request) {
    return _handle(() async {
      final ownerId = _parseId(request.context['userId']);
      final body = await _readBody(request);
      final roomId = _parseId(body['room_id']);

      final code = await _tenantRepository.createInvitation(
        ownerId: ownerId,
        roomId: roomId,
      );

      return _json(201, {
        'message': 'Undangan berhasil dibuat',
        'data': {'room_id': roomId, 'code': code, 'expires_in_hours': 24},
      });
    });
  }

  // POST /api/tenants/join
  Future<Response> joinRoom(Request request) {
    return _handle(() async {
      final userId = _parseId(request.context['userId']);
      final body = await _readBody(request);
      final code = body['code']?.toString().trim() ?? '';

      if (!RegExp(r'^[A-Za-z0-9_-]{22}$').hasMatch(code)) {
        return _json(400, {'message': 'Format kode undangan tidak valid'});
      }

      await _tenantRepository.redeemInvitation(userId: userId, code: code);

      return _json(201, {'message': 'Berhasil terhubung dengan kamar kos'});
    });
  }

  // GET /api/tenants/room/:roomId
  Future<Response> getTenantsByRoom(Request request, String roomId) {
    return _handle(() async {
      final ownerId = _parseId(request.context['userId']);

      final tenants = await _tenantRepository.getTenantsByRoom(
        ownerId: ownerId,
        roomId: _parseId(roomId),
      );

      return _json(200, {
        'message': 'Data penghuni berhasil diambil',
        'data': tenants,
      });
    });
  }

  // GET /api/tenants/me
  Future<Response> getMyTenancy(Request request) {
    return _handle(() async {
      final userId = _parseId(request.context['userId']);

      final tenancy = await _tenantRepository.getMyTenancy(userId: userId);

      return _json(200, {
        'message': tenancy == null
            ? 'Belum terhubung dengan kamar kos'
            : 'Informasi kos berhasil diambil',
        'data': tenancy,
      });
    });
  }

  // PUT /api/tenants/:id/checkout
  Future<Response> checkoutTenant(Request request, String id) {
    return _handle(() async {
      final ownerId = _parseId(request.context['userId']);

      await _tenantRepository.checkoutTenant(
        ownerId: ownerId,
        tenantId: _parseId(id),
      );

      return _json(200, {'message': 'Checkout penghuni berhasil'});
    });
  }
}

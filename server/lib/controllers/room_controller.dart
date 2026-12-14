import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../database/room_repository.dart';

class RoomController {
  final RoomRepository _roomRepository = RoomRepository();

  // Mengambil semua kamar dalam properti milik pemilik.
  Future<Response> getRoomsByProperty(Request request) async {
    try {
      final ownerId = int.parse(request.context['userId'].toString());
      final propertyId = int.parse(request.url.pathSegments[1]);

      final rooms = await _roomRepository.getRoomsByProperty(
        propertyId: propertyId,
        ownerId: ownerId,
      );

      return Response.ok(
        jsonEncode({'message': 'Data kamar berhasil diambil', 'data': rooms}),
        headers: {'content-type': 'application/json'},
      );
    } on FormatException {
      return Response.badRequest(
        body: jsonEncode({'message': 'ID properti tidak valid'}),
        headers: {'content-type': 'application/json'},
      );
    } catch (e) {
      return Response.internalServerError(
        body: jsonEncode({'message': 'Gagal mengambil data kamar'}),
        headers: {'content-type': 'application/json'},
      );
    }
  }

  // Mengambil detail kamar berdasarkan ID dan pemilik.
  Future<Response> getRoomDetail(Request request) async {
    try {
      final ownerId = int.parse(request.context['userId'].toString());
      final roomId = int.parse(request.url.pathSegments.last);

      final room = await _roomRepository.getRoomById(
        roomId: roomId,
        ownerId: ownerId,
      );

      if (room == null) {
        return Response.notFound(
          jsonEncode({'message': 'Kamar tidak ditemukan'}),
          headers: {'content-type': 'application/json'},
        );
      }

      return Response.ok(
        jsonEncode({'message': 'Detail kamar berhasil diambil', 'data': room}),
        headers: {'content-type': 'application/json'},
      );
    } on FormatException {
      return Response.badRequest(
        body: jsonEncode({'message': 'ID kamar tidak valid'}),
        headers: {'content-type': 'application/json'},
      );
    } catch (e) {
      return Response.internalServerError(
        body: jsonEncode({'message': 'Gagal mengambil detail kamar'}),
        headers: {'content-type': 'application/json'},
      );
    }
  }

  // Menambahkan kamar baru.
  Future<Response> createRoom(Request request) async {
    try {
      final ownerId = int.parse(request.context['userId'].toString());
      final propertyId = int.parse(request.url.pathSegments[1]);

      final body = jsonDecode(await request.readAsString());

      if (body is! Map<String, dynamic>) {
        return Response.badRequest(
          body: jsonEncode({'message': 'Format data tidak valid'}),
          headers: {'content-type': 'application/json'},
        );
      }

      final roomName = body['room_name']?.toString().trim() ?? '';
      final roomType = body['room_type']?.toString().trim();
      final price = double.tryParse(body['price'].toString());
      final capacity = int.tryParse(body['capacity']?.toString() ?? '1');
      final status = body['status']?.toString() ?? 'tersedia';
      final description = body['description']?.toString().trim();

      const allowedStatuses = ['tersedia', 'terisi', 'perbaikan'];

      if (roomName.isEmpty ||
          price == null ||
          price < 0 ||
          capacity == null ||
          capacity < 1 ||
          !allowedStatuses.contains(status)) {
        return Response.badRequest(
          body: jsonEncode({
            'message': 'Data kamar tidak valid. Periksa nama, harga, kapasitas, dan status.',
          }),
          headers: {'content-type': 'application/json'},
        );
      }

      final created = await _roomRepository.createRoom(
        ownerId: ownerId,
        propertyId: propertyId,
        roomName: roomName,
        roomType: roomType?.isEmpty == true ? null : roomType,
        price: price,
        capacity: capacity,
        status: status,
        description: description?.isEmpty == true ? null : description,
      );

      if (!created) {
        return Response.notFound(
          jsonEncode({'message': 'Properti tidak ditemukan'}),
          headers: {'content-type': 'application/json'},
        );
      }

      return Response(
        201,
        body: jsonEncode({'message': 'Kamar berhasil ditambahkan'}),
        headers: {'content-type': 'application/json'},
      );
    } on FormatException {
      return Response.badRequest(
        body: jsonEncode({'message': 'ID properti tidak valid'}),
        headers: {'content-type': 'application/json'},
      );
    } catch (e) {
      return Response.internalServerError(
        body: jsonEncode({'message': 'Gagal menambahkan kamar'}),
        headers: {'content-type': 'application/json'},
      );
    }
  }

  // Memperbarui informasi kamar.
  Future<Response> updateRoom(Request request) async {
    try {
      final ownerId = int.parse(request.context['userId'].toString());
      final roomId = int.parse(request.url.pathSegments.last);

      final body = jsonDecode(await request.readAsString());

      if (body is! Map<String, dynamic>) {
        return Response.badRequest(
          body: jsonEncode({'message': 'Format data tidak valid'}),
          headers: {'content-type': 'application/json'},
        );
      }

      final roomName = body['room_name']?.toString().trim() ?? '';
      final roomType = body['room_type']?.toString().trim();
      final price = double.tryParse(body['price'].toString());
      final capacity = int.tryParse(body['capacity']?.toString() ?? '');
      final status = body['status']?.toString() ?? '';
      final description = body['description']?.toString().trim();

      const allowedStatuses = ['tersedia', 'terisi', 'perbaikan'];

      if (roomName.isEmpty ||
          price == null ||
          price < 0 ||
          capacity == null ||
          capacity < 1 ||
          !allowedStatuses.contains(status)) {
        return Response.badRequest(
          body: jsonEncode({'message': 'Data kamar tidak valid'}),
          headers: {'content-type': 'application/json'},
        );
      }

      final updated = await _roomRepository.updateRoom(
        roomId: roomId,
        ownerId: ownerId,
        roomName: roomName,
        roomType: roomType?.isEmpty == true ? null : roomType,
        price: price,
        capacity: capacity,
        status: status,
        description: description?.isEmpty == true ? null : description,
      );

      if (!updated) {
        return Response.notFound(
          jsonEncode({'message': 'Kamar tidak ditemukan'}),
          headers: {'content-type': 'application/json'},
        );
      }

      return Response.ok(
        jsonEncode({'message': 'Kamar berhasil diperbarui'}),
        headers: {'content-type': 'application/json'},
      );
    } on FormatException {
      return Response.badRequest(
        body: jsonEncode({'message': 'ID kamar tidak valid'}),
        headers: {'content-type': 'application/json'},
      );
    } catch (e) {
      return Response.internalServerError(
        body: jsonEncode({'message': 'Gagal memperbarui kamar'}),
        headers: {'content-type': 'application/json'},
      );
    }
  }

  // Menghapus kamar.
  Future<Response> deleteRoom(Request request) async {
    try {
      final ownerId = int.parse(request.context['userId'].toString());
      final roomId = int.parse(request.url.pathSegments.last);

      final deleted = await _roomRepository.deleteRoom(
        roomId: roomId,
        ownerId: ownerId,
      );

      if (!deleted) {
        return Response.notFound(
          jsonEncode({'message': 'Kamar tidak ditemukan'}),
          headers: {'content-type': 'application/json'},
        );
      }

      return Response.ok(
        jsonEncode({'message': 'Kamar berhasil dihapus'}),
        headers: {'content-type': 'application/json'},
      );
    } on FormatException {
      return Response.badRequest(
        body: jsonEncode({'message': 'ID kamar tidak valid'}),
        headers: {'content-type': 'application/json'},
      );
    } catch (e) {
      return Response.internalServerError(
        body: jsonEncode({'message': 'Gagal menghapus kamar'}),
        headers: {'content-type': 'application/json'},
      );
    }
  }
}

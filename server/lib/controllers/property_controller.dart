import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../database/property_repository.dart';

class PropertyController {
  final PropertyRepository _propertyRepository = PropertyRepository();

  // Mengambil semua properti milik pemilik yang sedang login
  Future<Response> getMyProperties(Request request) async {
    try {
      final ownerId = int.parse(request.context['userId'].toString());

      final properties = await _propertyRepository.getPropertiesByOwner(
        ownerId,
      );

      return Response.ok(
        jsonEncode({
          'message': 'Data properti berhasil diambil',
          'data': properties,
        }),
        headers: {'content-type': 'application/json'},
      );
    } catch (e) {
      return Response.internalServerError(
        body: jsonEncode({'message': 'Gagal mengambil data properti'}),
        headers: {'content-type': 'application/json'},
      );
    }
  }

  // Mengambil detail properti berdasarkan ID dan pemilik
  Future<Response> getPropertyDetail(Request request) async {
    try {
      final ownerId = int.parse(request.context['userId'].toString());

      final propertyId = int.parse(request.url.pathSegments.last);

      final property = await _propertyRepository.getPropertyById(
        propertyId: propertyId,
        ownerId: ownerId,
      );

      if (property == null) {
        return Response.notFound(
          jsonEncode({'message': 'Properti tidak ditemukan'}),
          headers: {'content-type': 'application/json'},
        );
      }

      return Response.ok(
        jsonEncode({
          'message': 'Detail properti berhasil diambil',
          'data': property,
        }),
        headers: {'content-type': 'application/json'},
      );
    } catch (e) {
      return Response.badRequest(
        body: jsonEncode({'message': 'ID properti tidak valid'}),
        headers: {'content-type': 'application/json'},
      );
    }
  }

  // Menambahkan properti baru
  Future<Response> createProperty(Request request) async {
    try {
      final ownerId = int.parse(request.context['userId'].toString());

      final body = jsonDecode(await request.readAsString());

      if (body is! Map<String, dynamic>) {
        return Response.badRequest(
          body: jsonEncode({'message': 'Format data tidak valid'}),
          headers: {'content-type': 'application/json'},
        );
      }

      final name = body['name']?.toString().trim() ?? '';
      final address = body['address']?.toString().trim() ?? '';
      final description = body['description']?.toString().trim();

      if (name.isEmpty || address.isEmpty) {
        return Response.badRequest(
          body: jsonEncode({'message': 'Nama dan alamat properti wajib diisi'}),
          headers: {'content-type': 'application/json'},
        );
      }

      await _propertyRepository.createProperty(
        ownerId: ownerId,
        name: name,
        address: address,
        description: description?.isEmpty == true ? null : description,
      );

      return Response(
        201,
        body: jsonEncode({'message': 'Properti berhasil ditambahkan'}),
        headers: {'content-type': 'application/json'},
      );
    } catch (e) {
      return Response.internalServerError(
        body: jsonEncode({'message': 'Gagal menambahkan properti'}),
        headers: {'content-type': 'application/json'},
      );
    }
  }

  Future<Response> updateProperty(Request request) async {
    try {
      final ownerId = int.parse(request.context['userId'].toString());

      final propertyId = int.parse(request.url.pathSegments.last);

      final body = jsonDecode(await request.readAsString());

      if (body is! Map<String, dynamic>) {
        return Response.badRequest(
          body: jsonEncode({'message': 'Format data tidak valid'}),
          headers: {'content-type': 'application/json'},
        );
      }

      final name = body['name']?.toString().trim() ?? '';
      final address = body['address']?.toString().trim() ?? '';
      final description = body['description']?.toString().trim();

      if (name.isEmpty || address.isEmpty) {
        return Response.badRequest(
          body: jsonEncode({'message': 'Nama dan alamat properti wajib diisi'}),
          headers: {'content-type': 'application/json'},
        );
      }

      final updated = await _propertyRepository.updateProperty(
        propertyId: propertyId,
        ownerId: ownerId,
        name: name,
        address: address,
        description: description?.isEmpty == true ? null : description,
      );

      if (!updated) {
        return Response.notFound(
          jsonEncode({'message': 'Properti tidak ditemukan'}),
          headers: {'content-type': 'application/json'},
        );
      }

      return Response.ok(
        jsonEncode({'message': 'Properti berhasil diperbarui'}),
        headers: {'content-type': 'application/json'},
      );
    } catch (e) {
      return Response.internalServerError(
        body: jsonEncode({'message': 'Gagal memperbarui properti'}),
        headers: {'content-type': 'application/json'},
      );
    }
  }

  Future<Response> deleteProperty(Request request) async {
    try {
      final ownerId = int.parse(request.context['userId'].toString());

      final propertyId = int.parse(request.url.pathSegments.last);

      final deleted = await _propertyRepository.deleteProperty(
        propertyId: propertyId,
        ownerId: ownerId,
      );

      if (!deleted) {
        return Response.notFound(
          jsonEncode({'message': 'Properti tidak ditemukan'}),
          headers: {'content-type': 'application/json'},
        );
      }

      return Response.ok(
        jsonEncode({'message': 'Properti berhasil dihapus'}),
        headers: {'content-type': 'application/json'},
      );
    } catch (e) {
      return Response.internalServerError(
        body: jsonEncode({'message': 'Gagal menghapus properti'}),
        headers: {'content-type': 'application/json'},
      );
    }
  }
}

import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../database/complaint_repository.dart';

class ComplaintController {
  ComplaintController({ComplaintRepository? repository})
    : _complaintRepository = repository ?? ComplaintRepository();

  static const int maxTitleLength = 150;
  static const int maxTextLength = 2000;

  // Status asal beserta status tujuan yang diperbolehkan.
  static const Map<String, List<String>> _transitions = {
    'menunggu': ['diproses', 'selesai', 'ditolak'],
    'diproses': ['selesai', 'ditolak'],
    'selesai': [],
    'ditolak': [],
  };

  final ComplaintRepository _complaintRepository;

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

  bool _isOwner(Request request) => request.context['role'] == 'pemilik';

  // Penanganan error terpusat.
  Future<Response> _handle(Future<Response> Function() action) async {
    try {
      return await action();
    } on FormatException {
      return _json(400, {'message': 'Data atau format request tidak valid'});
    } catch (e) {
      print('Complaint API error: ${e.runtimeType}');

      return _json(500, {'message': 'Terjadi kesalahan pada server'});
    }
  }

  // POST /api/complaints/
  Future<Response> createComplaint(Request request) {
    return _handle(() async {
      final userId = _parseId(request.context['userId']);
      final body = await _readBody(request);
      final title = body['title']?.toString().trim() ?? '';
      final description = body['description']?.toString().trim() ?? '';

      if (title.isEmpty || description.isEmpty) {
        return _json(400, {
          'message': 'Judul dan deskripsi pengaduan wajib diisi',
        });
      }

      if (title.length > maxTitleLength) {
        return _json(400, {
          'message': 'Judul pengaduan maksimal $maxTitleLength karakter',
        });
      }

      if (description.length > maxTextLength) {
        return _json(400, {
          'message': 'Deskripsi pengaduan maksimal $maxTextLength karakter',
        });
      }

      final id = await _complaintRepository.createComplaint(
        userId: userId,
        title: title,
        description: description,
      );

      if (id == null) {
        return _json(400, {'message': 'Kamu belum terhubung dengan kamar kos'});
      }

      return _json(201, {
        'message': 'Pengaduan berhasil dikirim',
        'data': {'id': id, 'status': 'menunggu'},
      });
    });
  }

  // GET /api/complaints/?status=menunggu
  Future<Response> getComplaints(Request request) {
    return _handle(() async {
      final userId = _parseId(request.context['userId']);
      final status = request.url.queryParameters['status'];

      if (status != null && !_transitions.containsKey(status)) {
        return _json(400, {'message': 'Status pengaduan tidak valid'});
      }

      final complaints = await _complaintRepository.getComplaints(
        userId: userId,
        isOwner: _isOwner(request),
        status: status,
      );

      return _json(200, {
        'message': 'Data pengaduan berhasil diambil',
        'data': complaints,
      });
    });
  }

  // GET /api/complaints/:id
  Future<Response> getComplaintDetail(Request request, String id) {
    return _handle(() async {
      final complaint = await _complaintRepository.getComplaintById(
        complaintId: _parseId(id),
        userId: _parseId(request.context['userId']),
        isOwner: _isOwner(request),
      );

      if (complaint == null) {
        return _json(404, {'message': 'Pengaduan tidak ditemukan'});
      }

      return _json(200, {
        'message': 'Detail pengaduan berhasil diambil',
        'data': complaint,
      });
    });
  }

  // PUT /api/complaints/:id/status
  Future<Response> updateStatus(Request request, String id) {
    return _handle(() async {
      final ownerId = _parseId(request.context['userId']);
      final complaintId = _parseId(id);
      final body = await _readBody(request);
      final newStatus = body['status']?.toString() ?? '';
      final response = body['response']?.toString().trim() ?? '';

      if (!_transitions.containsKey(newStatus)) {
        return _json(400, {'message': 'Status pengaduan tidak valid'});
      }

      if (response.length > maxTextLength) {
        return _json(400, {
          'message': 'Tanggapan maksimal $maxTextLength karakter',
        });
      }

      if (newStatus == 'ditolak' && response.isEmpty) {
        return _json(400, {'message': 'Alasan penolakan wajib diisi'});
      }

      final complaint = await _complaintRepository.getComplaintById(
        complaintId: complaintId,
        userId: ownerId,
        isOwner: true,
      );

      if (complaint == null) {
        return _json(404, {'message': 'Pengaduan tidak ditemukan'});
      }

      final currentStatus = complaint['status'].toString();

      if (!(_transitions[currentStatus] ?? const []).contains(newStatus)) {
        return _json(409, {
          'message':
              'Status pengaduan tidak dapat diubah dari '
              '$currentStatus ke $newStatus',
        });
      }

      final updated = await _complaintRepository.updateStatus(
        complaintId: complaintId,
        ownerId: ownerId,
        currentStatus: currentStatus,
        newStatus: newStatus,
        response: response.isEmpty ? null : response,
      );

      if (!updated) {
        return _json(409, {
          'message': 'Pengaduan sudah berubah. Muat ulang lalu coba lagi.',
        });
      }

      return _json(200, {'message': 'Status pengaduan berhasil diperbarui'});
    });
  }
}

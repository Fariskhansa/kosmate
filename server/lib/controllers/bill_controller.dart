import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../database/bill_repository.dart';

class BillController {
  final BillRepository _billRepository = BillRepository();

  Response _json(int status, Map<String, dynamic> body) {
    return Response(
      status,
      body: jsonEncode(body),
      headers: {'content-type': 'application/json'},
    );
  }

  int _parseId(dynamic value) {
    final id = int.tryParse(value.toString());
    if (id == null || id <= 0) {
      throw const FormatException('ID tidak valid');
    }
    return id;
  }

  Future<Map<String, dynamic>> _readBody(Request request) async {
    final body = jsonDecode(await request.readAsString());
    if (body is! Map<String, dynamic>) {
      throw const FormatException('Format data tidak valid');
    }
    return body;
  }

  Future<Response> _handle(Future<Response> Function() action) async {
    try {
      return await action();
    } on BillException catch (e) {
      return _json(e.statusCode, {'message': e.message});
    } on FormatException {
      return _json(400, {'message': 'Data atau format request tidak valid'});
    } catch (e) {
      print('Bill API error: ${e.runtimeType}');
      return _json(500, {'message': 'Terjadi kesalahan pada server'});
    }
  }

  Future<Response> createBill(Request request) {
    return _handle(() async {
      final ownerId = _parseId(request.context['userId']);
      final body = await _readBody(request);
      final propertyId = _parseId(body['property_id']);
      final roomId = _parseId(body['room_id']);
      final tenantId = _parseId(body['tenant_id']);
      final title = body['title']?.toString().trim() ?? '';
      final billingPeriod = body['billing_period']?.toString() ?? '';
      final amount = num.tryParse(body['amount']?.toString() ?? '');
      final dueDate = body['due_date']?.toString() ?? '';
      final notes = body['notes']?.toString().trim();

      if (title.isEmpty ||
          !_isBillingPeriod(billingPeriod) ||
          amount == null ||
          !amount.isFinite ||
          amount <= 0 ||
          !_isDate(dueDate)) {
        return _json(400, {'message': 'Data tagihan tidak valid'});
      }

      final created = await _billRepository.createBill(
        ownerId: ownerId,
        propertyId: propertyId,
        roomId: roomId,
        tenantId: tenantId,
        title: title,
        billingPeriod: billingPeriod,
        amount: amount,
        dueDate: dueDate,
        notes: notes?.isEmpty == true ? null : notes,
      );

      if (!created) {
        return _json(404, {
          'message': 'Properti, kamar, atau penghuni aktif tidak ditemukan',
        });
      }

      return _json(201, {'message': 'Tagihan berhasil dibuat'});
    });
  }

  Future<Response> updateBill(Request request, String id) {
    return _handle(() async {
      final ownerId = _parseId(request.context['userId']);
      final billId = _parseId(id);
      final body = await _readBody(request);
      final propertyId = _parseId(body['property_id']);
      final roomId = _parseId(body['room_id']);
      final tenantId = _parseId(body['tenant_id']);
      final title = body['title']?.toString().trim() ?? '';
      final billingPeriod = body['billing_period']?.toString() ?? '';
      final amount = num.tryParse(body['amount']?.toString() ?? '');
      final dueDate = body['due_date']?.toString() ?? '';
      final notes = body['notes']?.toString().trim();

      if (title.isEmpty ||
          !_isBillingPeriod(billingPeriod) ||
          amount == null ||
          !amount.isFinite ||
          amount <= 0 ||
          !_isDate(dueDate)) {
        return _json(400, {'message': 'Data tagihan tidak valid'});
      }

      final result = await _billRepository.updateUnpaidBill(
        billId: billId,
        ownerId: ownerId,
        propertyId: propertyId,
        roomId: roomId,
        tenantId: tenantId,
        title: title,
        billingPeriod: billingPeriod,
        amount: amount,
        dueDate: dueDate,
        notes: notes?.isEmpty == true ? null : notes,
      );

      switch (result) {
        case BillUpdateResult.updated:
          return _json(200, {'message': 'Tagihan berhasil diperbarui'});
        case BillUpdateResult.notFound:
          return _json(404, {'message': 'Tagihan tidak ditemukan'});
        case BillUpdateResult.notUnpaid:
          return _json(409, {
            'message': 'Tagihan hanya dapat diubah jika berstatus unpaid',
          });
        case BillUpdateResult.invalidRelationship:
          return _json(404, {
            'message': 'Properti, kamar, atau penghuni aktif tidak ditemukan',
          });
      }
    });
  }

  Future<Response> getBills(Request request) {
    return _handle(() async {
      final role = request.context['role'];
      final status = request.url.queryParameters['status'];
      final billingPeriod = request.url.queryParameters['billing_period'];
      const allowedStatuses = [
        'unpaid',
        'pending_verification',
        'paid',
        'rejected',
        'overdue',
      ];
      if (status != null && !allowedStatuses.contains(status)) {
        return _json(400, {'message': 'Filter status tidak valid'});
      }
      if (billingPeriod != null && !_isBillingPeriod(billingPeriod)) {
        return _json(400, {'message': 'Filter billing_period tidak valid'});
      }

      final bills = role == 'pemilik'
          ? await _billRepository.getBills(
              ownerId: _parseId(request.context['userId']),
              status: status,
              billingPeriod: billingPeriod,
            )
          : await _billRepository.getBills(
              tenantUserId: _parseId(request.context['userId']),
              status: status,
              billingPeriod: billingPeriod,
            );

      return _json(200, {
        'message': 'Data tagihan berhasil diambil',
        'data': bills,
      });
    });
  }

  Future<Response> getBillDetail(Request request, String id) {
    return _handle(() async {
      final billId = _parseId(id);
      final role = request.context['role'];
      final bill = role == 'pemilik'
          ? await _billRepository.getBillById(
              billId: billId,
              ownerId: _parseId(request.context['userId']),
            )
          : await _billRepository.getBillById(
              billId: billId,
              tenantUserId: _parseId(request.context['userId']),
            );

      if (bill == null) {
        return _json(404, {'message': 'Tagihan tidak ditemukan'});
      }
      return _json(200, {
        'message': 'Detail tagihan berhasil diambil',
        'data': bill,
      });
    });
  }

  Future<Response> deleteBill(Request request, String id) {
    return _handle(() async {
      final result = await _billRepository.deleteUnpaidBill(
        billId: _parseId(id),
        ownerId: _parseId(request.context['userId']),
      );

      switch (result) {
        case BillDeleteResult.deleted:
          return _json(200, {'message': 'Tagihan berhasil dihapus'});
        case BillDeleteResult.notFound:
          return _json(404, {'message': 'Tagihan tidak ditemukan'});
        case BillDeleteResult.notUnpaid:
          return _json(409, {
            'message': 'Tagihan hanya dapat dihapus jika berstatus unpaid',
          });
      }
    });
  }

  bool _isDate(String value) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (match == null) {
      return false;
    }
    final date = DateTime.tryParse(value);
    return date != null && date.toIso8601String().substring(0, 10) == value;
  }

  bool _isBillingPeriod(String value) {
    return RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(value);
  }
}

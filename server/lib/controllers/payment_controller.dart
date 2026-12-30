import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../database/payment_repository.dart';

class PaymentController {
  final PaymentRepository _paymentRepository = PaymentRepository();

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
    } on PaymentException catch (e) {
      return _json(e.statusCode, {'message': e.message});
    } on FormatException {
      return _json(400, {'message': 'Data atau format request tidak valid'});
    } catch (e) {
      print('Payment API error: ${e.runtimeType}');
      return _json(500, {'message': 'Terjadi kesalahan pada server'});
    }
  }

  Future<Response> confirmPayment(Request request) {
    return _handle(() async {
      final userId = _parseId(request.context['userId']);
      final body = await _readBody(request);
      final billId = _parseId(body['bill_id']);
      final amountPaid = num.tryParse(body['amount_paid']?.toString() ?? '');
      final paymentMethod = body['payment_method']?.toString().trim() ?? '';
      final proofUrl = (body['proof_image'] ?? body['proof_url'])
          ?.toString()
          .trim();
      final tenantNote = body['tenant_note']?.toString().trim();
      final paymentDate = body['payment_date']?.toString() ?? _today();
      const allowedMethods = ['transfer_bank', 'ewallet', 'cash'];

      if (amountPaid == null ||
          !amountPaid.isFinite ||
          amountPaid <= 0 ||
          !allowedMethods.contains(paymentMethod) ||
          !_isDate(paymentDate) ||
          proofUrl?.isEmpty == true) {
        return _json(400, {'message': 'Data pembayaran tidak valid'});
      }

      await _paymentRepository.confirmPayment(
        userId: userId,
        billId: billId,
        amountPaid: amountPaid,
        paymentMethod: paymentMethod,
        paymentDate: paymentDate,
        proofUrl: proofUrl,
        tenantNote: tenantNote?.isEmpty == true ? null : tenantNote,
      );

      return _json(201, {'message': 'Konfirmasi pembayaran berhasil diajukan'});
    });
  }

  Future<Response> verifyPayment(Request request, String id) {
    return _handle(() async {
      final ownerId = _parseId(request.context['userId']);
      final body = await _readBody(request);
      final action = body['action']?.toString();
      final rejectionReason = body['rejection_reason']?.toString().trim();

      if (action != 'approve' && action != 'reject') {
        return _json(400, {'message': "Action harus 'approve' atau 'reject'"});
      }
      if (action == 'reject' &&
          (rejectionReason == null || rejectionReason.isEmpty)) {
        return _json(400, {'message': 'Alasan penolakan wajib diisi'});
      }

      await _paymentRepository.verifyPayment(
        paymentId: _parseId(id),
        ownerId: ownerId,
        verifiedBy: ownerId,
        approve: action == 'approve',
        rejectionReason: rejectionReason,
      );

      return _json(200, {
        'message': action == 'approve'
            ? 'Pembayaran berhasil disetujui'
            : 'Pembayaran berhasil ditolak',
      });
    });
  }

  Future<Response> getPaymentHistory(Request request) {
    return _handle(() async {
      final role = request.context['role'];
      final billingPeriod = request.url.queryParameters['billing_period'];
      final verificationStatus =
          request.url.queryParameters['verification_status'];
      const allowedVerificationStatuses = ['pending', 'approved', 'rejected'];

      if (billingPeriod != null &&
          !RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(billingPeriod)) {
        return _json(400, {'message': 'Filter billing_period tidak valid'});
      }
      if (verificationStatus != null &&
          !allowedVerificationStatuses.contains(verificationStatus)) {
        return _json(400, {
          'message': 'Filter verification_status tidak valid',
        });
      }

      final payments = role == 'pemilik'
          ? await _paymentRepository.getPaymentHistory(
              ownerId: _parseId(request.context['userId']),
              billingPeriod: billingPeriod,
              verificationStatus: verificationStatus,
            )
          : await _paymentRepository.getPaymentHistory(
              tenantUserId: _parseId(request.context['userId']),
              billingPeriod: billingPeriod,
              verificationStatus: verificationStatus,
            );

      return _json(200, {
        'message': 'Riwayat pembayaran berhasil diambil',
        'data': payments,
      });
    });
  }

  String _today() => DateTime.now().toUtc().toIso8601String().substring(0, 10);

  bool _isDate(String value) {
    final date = DateTime.tryParse(value);
    return RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value) &&
        date != null &&
        date.toIso8601String().substring(0, 10) == value;
  }
}

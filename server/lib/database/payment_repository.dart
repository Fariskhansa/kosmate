import 'package:kosmate_server/database/database_connection.dart';

class PaymentException implements Exception {
  final String message;
  final int statusCode;

  const PaymentException(this.message, this.statusCode);

  @override
  String toString() => message;
}

class PaymentRepository {
  Future<void> confirmPayment({
    required int userId,
    required int billId,
    required num amountPaid,
    required String paymentMethod,
    required String paymentDate,
    String? proofUrl,
    String? tenantNote,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      await connection.execute('START TRANSACTION');

      try {
        final billResult = await connection.execute(
          '''
          SELECT b.id, b.owner_id, b.tenant_id, b.amount, b.status
          FROM bills b
          INNER JOIN tenants t ON t.id = b.tenant_id
          WHERE b.id = :bill_id
            AND t.user_id = :user_id
            AND t.status = 'aktif'
          FOR UPDATE
          ''',
          {'bill_id': billId, 'user_id': userId},
        );

        if (billResult.rows.isEmpty) {
          throw const PaymentException('Tagihan tidak ditemukan', 404);
        }

        final bill = billResult.rows.first.assoc();
        final status = bill['status'];
        if (!['unpaid', 'rejected', 'overdue'].contains(status)) {
          throw const PaymentException(
            'Tagihan tidak dapat menerima konfirmasi pembayaran',
            409,
          );
        }
        if (amountPaid != num.parse(bill['amount'].toString())) {
          throw const PaymentException(
            'Nominal pembayaran harus sama dengan nominal tagihan',
            400,
          );
        }

        await connection.execute(
          '''
          INSERT INTO payments (
            bill_id,
            tenant_id,
            owner_id,
            amount_paid,
            payment_method,
            proof_url,
            payment_date,
            tenant_note
          )
          VALUES (
            :bill_id,
            :tenant_id,
            :owner_id,
            :amount_paid,
            :payment_method,
            :proof_url,
            :payment_date,
            :tenant_note
          )
          ''',
          {
            'bill_id': billId,
            'tenant_id': int.parse(bill['tenant_id'].toString()),
            'owner_id': int.parse(bill['owner_id'].toString()),
            'amount_paid': amountPaid,
            'payment_method': paymentMethod,
            'proof_url': proofUrl,
            'payment_date': paymentDate,
            'tenant_note': tenantNote,
          },
        );

        await connection.execute(
          '''
          UPDATE bills
          SET status = 'pending_verification'
          WHERE id = :bill_id
            AND tenant_id = :tenant_id
          ''',
          {
            'bill_id': billId,
            'tenant_id': int.parse(bill['tenant_id'].toString()),
          },
        );

        await connection.execute('COMMIT');
      } catch (_) {
        await connection.execute('ROLLBACK');
        rethrow;
      }
    } finally {
      await connection.close();
    }
  }

  Future<void> verifyPayment({
    required int paymentId,
    required int ownerId,
    required int verifiedBy,
    required bool approve,
    String? rejectionReason,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      await connection.execute('START TRANSACTION');

      try {
        final result = await connection.execute(
          '''
          SELECT p.bill_id, p.verification_status, b.status AS bill_status
          FROM payments p
          INNER JOIN bills b ON b.id = p.bill_id
          WHERE p.id = :payment_id
            AND p.owner_id = :owner_id
            AND b.owner_id = p.owner_id
          FOR UPDATE
          ''',
          {'payment_id': paymentId, 'owner_id': ownerId},
        );

        if (result.rows.isEmpty) {
          throw const PaymentException('Pembayaran tidak ditemukan', 404);
        }

        final payment = result.rows.first.assoc();
        if (payment['verification_status'] != 'pending' ||
            payment['bill_status'] != 'pending_verification') {
          throw const PaymentException(
            'Pembayaran ini sudah tidak menunggu verifikasi',
            409,
          );
        }

        final billId = int.parse(payment['bill_id'].toString());
        await connection.execute(
          '''
          UPDATE payments
          SET verification_status = :verification_status,
              rejection_reason = :rejection_reason,
              verified_by = :verified_by,
              verified_at = CURRENT_TIMESTAMP
          WHERE id = :payment_id
            AND owner_id = :owner_id
            AND verification_status = 'pending'
          ''',
          {
            'verification_status': approve ? 'approved' : 'rejected',
            'rejection_reason': approve ? null : rejectionReason,
            'verified_by': verifiedBy,
            'payment_id': paymentId,
            'owner_id': ownerId,
          },
        );

        await connection.execute(
          '''
          UPDATE bills
          SET status = :bill_status
          WHERE id = :bill_id
            AND owner_id = :owner_id
            AND status = 'pending_verification'
          ''',
          {
            'bill_status': approve ? 'paid' : 'rejected',
            'bill_id': billId,
            'owner_id': ownerId,
          },
        );

        await connection.execute('COMMIT');
      } catch (_) {
        await connection.execute('ROLLBACK');
        rethrow;
      }
    } finally {
      await connection.close();
    }
  }

  Future<List<Map<String, dynamic>>> getPaymentHistory({
    int? ownerId,
    int? tenantUserId,
    String? billingPeriod,
    String? verificationStatus,
  }) async {
    final accessCondition = ownerId != null
        ? 'p.owner_id = :owner_id'
        : 't.user_id = :user_id';
    final parameters = <String, dynamic>{};
    if (ownerId != null) {
      parameters['owner_id'] = ownerId;
    } else if (tenantUserId != null) {
      parameters['user_id'] = tenantUserId;
    } else {
      throw ArgumentError('Owner atau tenant harus ditentukan');
    }
    if (billingPeriod != null) {
      parameters['billing_period'] = billingPeriod;
    }
    if (verificationStatus != null) {
      parameters['verification_status'] = verificationStatus;
    }

    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute('''
        SELECT
          p.id,
          p.bill_id,
          p.tenant_id,
          p.owner_id,
          p.amount_paid,
          p.payment_method,
          p.proof_url,
          p.payment_date,
          p.tenant_note,
          p.verification_status,
          p.rejection_reason,
          p.verified_by,
          p.verified_at,
          p.created_at,
          b.title AS bill_title,
          b.billing_period,
          b.status AS bill_status
        FROM payments p
        INNER JOIN bills b ON b.id = p.bill_id
        INNER JOIN tenants t ON t.id = p.tenant_id
        WHERE $accessCondition
          ${ownerId != null ? 'AND b.owner_id = p.owner_id' : ''}
          ${billingPeriod != null ? 'AND b.billing_period = :billing_period' : ''}
          ${verificationStatus != null ? 'AND p.verification_status = :verification_status' : ''}
        ORDER BY p.created_at DESC, p.id DESC
        ''', parameters);

      return result.rows.map((row) => row.assoc()).toList();
    } finally {
      await connection.close();
    }
  }
}

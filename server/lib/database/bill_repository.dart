import 'package:kosmate_server/database/database_connection.dart';

enum BillDeleteResult { deleted, notFound, notUnpaid }

enum BillUpdateResult { updated, notFound, notUnpaid, invalidRelationship }

class BillException implements Exception {
  final String message;
  final int statusCode;

  const BillException(this.message, this.statusCode);

  @override
  String toString() => message;
}

class BillRepository {
  Future<bool> createBill({
    required int ownerId,
    required int propertyId,
    required int roomId,
    required int tenantId,
    required String title,
    required String billingPeriod,
    required num amount,
    required String dueDate,
    String? notes,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute(
        '''
        INSERT INTO bills (
          owner_id,
          property_id,
          room_id,
          tenant_id,
          title,
          billing_period,
          amount,
          due_date,
          notes
        )
        SELECT
          p.owner_id,
          p.id,
          r.id,
          t.id,
          :title,
          :billing_period,
          :amount,
          :due_date,
          :notes
        FROM properties p
        INNER JOIN rooms r ON r.property_id = p.id
        INNER JOIN tenants t ON t.room_id = r.id
        WHERE p.id = :property_id
          AND r.id = :room_id
          AND t.id = :tenant_id
          AND p.owner_id = :owner_id
          AND t.status = 'aktif'
        ''',
        {
          'owner_id': ownerId,
          'property_id': propertyId,
          'room_id': roomId,
          'tenant_id': tenantId,
          'title': title,
          'billing_period': billingPeriod,
          'amount': amount,
          'due_date': dueDate,
          'notes': notes,
        },
      );

      return result.affectedRows > BigInt.zero;
    } finally {
      await connection.close();
    }
  }

  Future<BillUpdateResult> updateUnpaidBill({
    required int billId,
    required int ownerId,
    required int propertyId,
    required int roomId,
    required int tenantId,
    required String title,
    required String billingPeriod,
    required num amount,
    required String dueDate,
    String? notes,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute(
        '''
        UPDATE bills b
        INNER JOIN properties p ON p.id = :property_id
        INNER JOIN rooms r ON r.id = :room_id AND r.property_id = p.id
        INNER JOIN tenants t
          ON t.id = :tenant_id
          AND t.room_id = r.id
          AND t.status = 'aktif'
        SET
          b.property_id = p.id,
          b.room_id = r.id,
          b.tenant_id = t.id,
          b.title = :title,
          b.billing_period = :billing_period,
          b.amount = :amount,
          b.due_date = :due_date,
          b.notes = :notes
        WHERE b.id = :bill_id
          AND b.owner_id = :owner_id
          AND p.owner_id = :owner_id
          AND b.status = 'unpaid'
        ''',
        {
          'property_id': propertyId,
          'room_id': roomId,
          'tenant_id': tenantId,
          'title': title,
          'billing_period': billingPeriod,
          'amount': amount,
          'due_date': dueDate,
          'notes': notes,
          'bill_id': billId,
          'owner_id': ownerId,
        },
      );

      if (result.affectedRows > BigInt.zero) {
        return BillUpdateResult.updated;
      }

      final existing = await connection.execute(
        '''
        SELECT status
        FROM bills
        WHERE id = :bill_id
          AND owner_id = :owner_id
        LIMIT 1
        ''',
        {'bill_id': billId, 'owner_id': ownerId},
      );
      if (existing.rows.isEmpty) {
        return BillUpdateResult.notFound;
      }
      if (existing.rows.first.assoc()['status'] != 'unpaid') {
        return BillUpdateResult.notUnpaid;
      }

      final relationship = await connection.execute(
        '''
        SELECT p.id
        FROM properties p
        INNER JOIN rooms r ON r.property_id = p.id
        INNER JOIN tenants t ON t.room_id = r.id
        WHERE p.id = :property_id
          AND p.owner_id = :owner_id
          AND r.id = :room_id
          AND t.id = :tenant_id
          AND t.status = 'aktif'
        LIMIT 1
        ''',
        {
          'property_id': propertyId,
          'owner_id': ownerId,
          'room_id': roomId,
          'tenant_id': tenantId,
        },
      );
      if (relationship.rows.isNotEmpty) {
        return BillUpdateResult.updated;
      }
      return BillUpdateResult.invalidRelationship;
    } finally {
      await connection.close();
    }
  }

  Future<List<Map<String, dynamic>>> getBills({
    int? ownerId,
    int? tenantUserId,
    String? status,
    String? billingPeriod,
  }) async {
    final conditions = <String>[];
    final parameters = <String, dynamic>{};

    if (ownerId != null) {
      conditions.add('b.owner_id = :owner_id');
      parameters['owner_id'] = ownerId;
    }
    if (tenantUserId != null) {
      conditions.add('t.user_id = :user_id');
      parameters['user_id'] = tenantUserId;
    }
    if (conditions.isEmpty) {
      throw ArgumentError('Owner atau tenant harus ditentukan');
    }
    if (status != null) {
      conditions.add('b.status = :status');
      parameters['status'] = status;
    }
    if (billingPeriod != null) {
      conditions.add('b.billing_period = :billing_period');
      parameters['billing_period'] = billingPeriod;
    }

    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute('''
        SELECT
          b.id,
          b.owner_id,
          b.property_id,
          b.room_id,
          b.tenant_id,
          b.title,
          b.billing_period,
          b.amount,
          b.due_date,
          b.status,
          b.notes,
          b.created_at,
          b.updated_at
        FROM bills b
        INNER JOIN tenants t ON t.id = b.tenant_id
        WHERE ${conditions.join(' AND ')}
        ORDER BY b.due_date DESC, b.created_at DESC
        ''', parameters);

      return result.rows.map((row) => row.assoc()).toList();
    } finally {
      await connection.close();
    }
  }

  Future<Map<String, dynamic>?> getBillById({
    required int billId,
    int? ownerId,
    int? tenantUserId,
  }) async {
    final accessCondition = ownerId != null
        ? 'b.owner_id = :owner_id'
        : 't.user_id = :user_id';
    final parameters = <String, dynamic>{'bill_id': billId};
    if (ownerId != null) {
      parameters['owner_id'] = ownerId;
    } else if (tenantUserId != null) {
      parameters['user_id'] = tenantUserId;
    } else {
      throw ArgumentError('Owner atau tenant harus ditentukan');
    }

    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute('''
        SELECT
          b.id,
          b.owner_id,
          b.property_id,
          b.room_id,
          b.tenant_id,
          b.title,
          b.billing_period,
          b.amount,
          b.due_date,
          b.status,
          b.notes,
          b.created_at,
          b.updated_at,
          p.id AS last_payment_id,
          p.amount_paid AS last_payment_amount_paid,
          p.payment_method AS last_payment_method,
          p.proof_url AS last_payment_proof_url,
          p.payment_date AS last_payment_date,
          p.tenant_note AS last_payment_tenant_note,
          p.verification_status AS last_payment_verification_status,
          p.rejection_reason AS last_payment_rejection_reason,
          p.verified_by AS last_payment_verified_by,
          p.verified_at AS last_payment_verified_at,
          p.created_at AS last_payment_created_at
        FROM bills b
        INNER JOIN tenants t ON t.id = b.tenant_id
        LEFT JOIN payments p ON p.id = (
          SELECT p2.id
          FROM payments p2
          WHERE p2.bill_id = b.id
          ORDER BY p2.created_at DESC, p2.id DESC
          LIMIT 1
        )
        WHERE b.id = :bill_id
          AND $accessCondition
        LIMIT 1
        ''', parameters);

      if (result.rows.isEmpty) {
        return null;
      }

      final bill = result.rows.first.assoc();
      final paymentId = bill.remove('last_payment_id');
      if (paymentId != null) {
        final payment = <String, dynamic>{};
        for (final key in bill.keys.toList()) {
          if (key.startsWith('last_payment_')) {
            payment[key.substring('last_payment_'.length)] = bill.remove(key);
          }
        }
        payment['id'] = paymentId;
        bill['last_payment'] = payment;
      } else {
        bill.removeWhere((key, _) => key.startsWith('last_payment_'));
        bill['last_payment'] = null;
      }

      return bill;
    } finally {
      await connection.close();
    }
  }

  Future<BillDeleteResult> deleteUnpaidBill({
    required int billId,
    required int ownerId,
  }) async {
    final connection = await DatabaseConnection.connect();

    try {
      final result = await connection.execute(
        '''
        DELETE FROM bills
        WHERE id = :bill_id
          AND owner_id = :owner_id
          AND status = 'unpaid'
        ''',
        {'bill_id': billId, 'owner_id': ownerId},
      );

      if (result.affectedRows > BigInt.zero) {
        return BillDeleteResult.deleted;
      }

      final existing = await connection.execute(
        '''
        SELECT status
        FROM bills
        WHERE id = :bill_id
          AND owner_id = :owner_id
        LIMIT 1
        ''',
        {'bill_id': billId, 'owner_id': ownerId},
      );
      if (existing.rows.isEmpty) {
        return BillDeleteResult.notFound;
      }
      return BillDeleteResult.notUnpaid;
    } finally {
      await connection.close();
    }
  }
}

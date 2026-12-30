class Bill {
  const Bill({
    required this.id,
    required this.ownerId,
    required this.propertyId,
    required this.roomId,
    required this.tenantId,
    required this.title,
    required this.billingPeriod,
    required this.amount,
    required this.dueDate,
    required this.status,
    this.notes,
    this.createdAt,
    this.updatedAt,
    this.lastPayment,
  });

  final int id;
  final int ownerId;
  final int propertyId;
  final int roomId;
  final int tenantId;
  final String title;
  final String billingPeriod;
  final num amount;
  final String dueDate;
  final String status;
  final String? notes;
  final String? createdAt;
  final String? updatedAt;
  final Payment? lastPayment;

  factory Bill.fromJson(Map<String, dynamic> json) {
    final lastPaymentJson = json['last_payment'];
    return Bill(
      id: _toInt(json['id']),
      ownerId: _toInt(json['owner_id']),
      propertyId: _toInt(json['property_id']),
      roomId: _toInt(json['room_id']),
      tenantId: _toInt(json['tenant_id']),
      title: json['title']?.toString() ?? '',
      billingPeriod: json['billing_period']?.toString() ?? '',
      amount: _toNum(json['amount']),
      dueDate: json['due_date']?.toString() ?? '',
      status: json['status']?.toString() ?? 'unpaid',
      notes: json['notes']?.toString(),
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
      lastPayment: lastPaymentJson is Map
          ? Payment.fromJson(Map<String, dynamic>.from(lastPaymentJson))
          : null,
    );
  }
}

class Payment {
  const Payment({
    required this.id,
    required this.billId,
    required this.amountPaid,
    required this.paymentMethod,
    required this.paymentDate,
    required this.verificationStatus,
    this.tenantId,
    this.ownerId,
    this.proofUrl,
    this.tenantNote,
    this.rejectionReason,
    this.verifiedBy,
    this.verifiedAt,
    this.createdAt,
    this.billTitle,
    this.billingPeriod,
    this.billStatus,
  });

  final int id;
  final int billId;
  final num amountPaid;
  final String paymentMethod;
  final String paymentDate;
  final String verificationStatus;
  final int? tenantId;
  final int? ownerId;
  final String? proofUrl;
  final String? tenantNote;
  final String? rejectionReason;
  final int? verifiedBy;
  final String? verifiedAt;
  final String? createdAt;
  final String? billTitle;
  final String? billingPeriod;
  final String? billStatus;

  factory Payment.fromJson(Map<String, dynamic> json) {
    return Payment(
      id: _toInt(json['id']),
      billId: _toInt(json['bill_id']),
      amountPaid: _toNum(json['amount_paid']),
      paymentMethod: json['payment_method']?.toString() ?? '',
      paymentDate: json['payment_date']?.toString() ?? '',
      verificationStatus: json['verification_status']?.toString() ?? 'pending',
      tenantId: _nullableInt(json['tenant_id']),
      ownerId: _nullableInt(json['owner_id']),
      proofUrl: (json['proof_image'] ?? json['proof_url'])?.toString(),
      tenantNote: json['tenant_note']?.toString(),
      rejectionReason: json['rejection_reason']?.toString(),
      verifiedBy: _nullableInt(json['verified_by']),
      verifiedAt: json['verified_at']?.toString(),
      createdAt: json['created_at']?.toString(),
      billTitle: json['bill_title']?.toString(),
      billingPeriod: json['billing_period']?.toString(),
      billStatus: json['bill_status']?.toString(),
    );
  }
}

int _toInt(dynamic value) => int.tryParse(value?.toString() ?? '') ?? 0;

int? _nullableInt(dynamic value) =>
    value == null ? null : int.tryParse(value.toString());

num _toNum(dynamic value) => num.tryParse(value?.toString() ?? '') ?? 0;

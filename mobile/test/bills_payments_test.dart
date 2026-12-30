import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/bill.dart';
import 'package:mobile/utils/bill_payment_formatters.dart';

void main() {
  group('Bills & Payments formatters', () {
    test('formats Rupiah with grouping and optional decimals', () {
      expect(formatRupiah(1250000), 'Rp 1.250.000');
      expect(formatRupiah(1250.5), 'Rp 1.250,50');
    });

    test('maps backend lifecycle statuses to Indonesian labels', () {
      expect(billStatusLabel('unpaid'), 'Belum Dibayar');
      expect(billStatusLabel('pending_verification'), 'Menunggu Konfirmasi');
      expect(billStatusLabel('paid'), 'Lunas');
      expect(billStatusLabel('rejected'), 'Ditolak');
      expect(billStatusLabel('overdue'), 'Terlambat');
    });

    test('formats date and tolerates missing or invalid values', () {
      expect(formatBillDate('2026-01-08'), '8 Jan 2026');
      expect(formatBillDate(''), '-');
      expect(formatBillDate('tanggal-tidak-valid'), 'tanggal-tidak-valid');
    });
  });

  group('Bills & Payments models', () {
    test('parses bill fields and the most recent payment', () {
      final bill = Bill.fromJson({
        'id': '14',
        'owner_id': '2',
        'property_id': '3',
        'room_id': '4',
        'tenant_id': '5',
        'title': 'Sewa Januari',
        'billing_period': '2026-01',
        'amount': '750000.00',
        'due_date': '2026-01-10',
        'status': 'pending_verification',
        'notes': null,
        'last_payment': {
          'id': '21',
          'amount_paid': '750000.00',
          'payment_method': 'transfer_bank',
          'proof_url': 'https://example.test/proof',
          'payment_date': '2026-01-08',
          'verification_status': 'pending',
        },
      });

      expect(bill.id, 14);
      expect(bill.amount, 750000);
      expect(bill.status, 'pending_verification');
      expect(bill.lastPayment?.id, 21);
      expect(bill.lastPayment?.proofUrl, 'https://example.test/proof');
    });

    test('parses payment history response fields and proof_image alias', () {
      final payment = Payment.fromJson({
        'id': 21,
        'bill_id': 14,
        'amount_paid': '750000.00',
        'payment_method': 'cash',
        'payment_date': '2026-01-08',
        'verification_status': 'rejected',
        'proof_image': 'catatan-bukti',
        'billing_period': '2026-01',
        'bill_status': 'rejected',
      });

      expect(payment.billId, 14);
      expect(payment.amountPaid, 750000);
      expect(payment.proofUrl, 'catatan-bukti');
      expect(payment.billingPeriod, '2026-01');
      expect(payment.billStatus, 'rejected');
    });
  });
}

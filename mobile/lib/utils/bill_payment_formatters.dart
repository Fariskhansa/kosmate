import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

String formatRupiah(num amount) {
  final fixed = amount.toStringAsFixed(2).split('.');
  final grouped = fixed.first.replaceAll(RegExp(r'\B(?=(\d{3})+(?!\d))'), '.');
  final decimals = fixed.last == '00' ? '' : ',${fixed.last}';
  return 'Rp $grouped$decimals';
}

String formatBillDate(String value) {
  final date = DateTime.tryParse(value);
  if (date == null) return value.isEmpty ? '-' : value;
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String billStatusLabel(String status) {
  return switch (status) {
    'unpaid' => 'Belum Dibayar',
    'pending_verification' || 'pending' => 'Menunggu Konfirmasi',
    'paid' || 'approved' => 'Lunas',
    'rejected' => 'Ditolak',
    'overdue' => 'Terlambat',
    _ => status,
  };
}

Color billStatusColor(String status) {
  return switch (status) {
    'unpaid' => AppTheme.accent,
    'pending_verification' || 'pending' => const Color(0xFF5977B8),
    'paid' || 'approved' => AppTheme.primary,
    'rejected' => AppTheme.error,
    'overdue' => const Color(0xFFB54747),
    _ => AppTheme.textSecondary,
  };
}

String paymentMethodLabel(String method) {
  return switch (method) {
    'transfer_bank' => 'Transfer Bank',
    'ewallet' => 'E-Wallet',
    'cash' => 'Tunai',
    _ => method,
  };
}

List<String?> billPeriodOptions({int months = 12}) {
  final now = DateTime.now();
  return [
    null,
    for (var offset = 0; offset < months; offset++)
      () {
        final date = DateTime(now.year, now.month - offset);
        return '${date.year}-${date.month.toString().padLeft(2, '0')}';
      }(),
  ];
}

String billPeriodLabel(String? period) => period ?? 'Semua periode';

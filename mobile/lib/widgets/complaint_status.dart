import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

const complaintStatusLabels = {
  'menunggu': 'Menunggu',
  'diproses': 'Diproses',
  'selesai': 'Selesai',
  'ditolak': 'Ditolak',
};

class ComplaintStatusChip extends StatelessWidget {
  const ComplaintStatusChip({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'menunggu' => const Color(0xFF9A5F0B),
      'diproses' => const Color(0xFF3F62B3),
      'selesai' => AppTheme.primaryDark,
      'ditolak' => AppTheme.error,
      _ => AppTheme.textSecondary,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        complaintStatusLabels[status] ?? status,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// Mengubah waktu dari server menjadi format dd/MM/yyyy HH:mm.
String formatComplaintDate(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '');

  if (date == null) return '-';

  String pad(int number) => number.toString().padLeft(2, '0');

  return '${pad(date.day)}/${pad(date.month)}/${date.year} '
      '${pad(date.hour)}:${pad(date.minute)}';
}

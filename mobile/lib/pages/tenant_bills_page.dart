import 'package:flutter/material.dart';

import '../models/bill.dart';
import '../services/bill_payment_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../utils/bill_payment_formatters.dart';
import '../widgets/app_components.dart';
import 'payment_form_dialog.dart';

class TenantBillsPage extends StatefulWidget {
  const TenantBillsPage({super.key});

  @override
  State<TenantBillsPage> createState() => _TenantBillsPageState();
}

class _TenantBillsPageState extends State<TenantBillsPage> {
  final _service = BillPaymentService();
  late Future<List<Bill>> _billsFuture;
  late Future<List<Payment>> _historyFuture;
  String _billPeriod = '';
  String _paymentPeriod = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _billsFuture = _service.getBills(
      billingPeriod: _billPeriod.isEmpty ? null : _billPeriod,
    );
    _historyFuture = _service.getPaymentHistory(
      billingPeriod: _paymentPeriod.isEmpty ? null : _paymentPeriod,
    );
  }

  Future<void> _refreshBills() async {
    setState(() {
      _billsFuture = _service.getBills(
        billingPeriod: _billPeriod.isEmpty ? null : _billPeriod,
      );
    });
    await _billsFuture;
  }

  Future<void> _refreshHistory() async {
    setState(() {
      _historyFuture = _service.getPaymentHistory(
        billingPeriod: _paymentPeriod.isEmpty ? null : _paymentPeriod,
      );
    });
    await _historyFuture;
  }

  String _error(Object error) =>
      error.toString().replaceFirst('Exception: ', '');

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_error(error)), backgroundColor: AppTheme.error),
    );
  }

  Future<void> _sendBillReminder(Bill bill) async {
    final sent = await NotificationService.showBillReminder(
      id: bill.id,
      title: 'Pengingat Tagihan KosMate',
      body:
          '${bill.title} (${formatRupiah(bill.amount)}) jatuh tempo '
          '${formatBillDate(bill.dueDate)}.',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          sent
              ? 'Notifikasi pengingat tagihan dikirim'
              : 'Izin notifikasi ditolak atau perangkat tidak mendukung notifikasi lokal.',
        ),
        backgroundColor: sent ? null : AppTheme.error,
      ),
    );
  }

  Future<void> _submitPayment(Bill bill) async {
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PaymentFormDialog(bill: bill),
    );
    if (body == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await _service.confirmPayment(body);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Konfirmasi pembayaran berhasil diajukan'),
        ),
      );
      setState(_reload);
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showBillDetail(Bill bill) async {
    try {
      final detail = await _service.getBill(bill.id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(detail.title),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _detailLine('Periode', detail.billingPeriod),
                  _detailLine('Nominal', formatRupiah(detail.amount)),
                  _detailLine('Jatuh tempo', formatBillDate(detail.dueDate)),
                  _detailLine('Status', billStatusLabel(detail.status)),
                  if (detail.notes?.isNotEmpty == true)
                    _detailLine('Catatan', detail.notes!),
                  if (detail.lastPayment != null) ...[
                    const Divider(height: 24),
                    const Text(
                      'Pembayaran terakhir',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    _detailLine(
                      'Nominal',
                      formatRupiah(detail.lastPayment!.amountPaid),
                    ),
                    _detailLine(
                      'Tanggal',
                      formatBillDate(detail.lastPayment!.paymentDate),
                    ),
                    _detailLine(
                      'Metode',
                      paymentMethodLabel(detail.lastPayment!.paymentMethod),
                    ),
                    _detailLine(
                      'Status',
                      billStatusLabel(detail.lastPayment!.verificationStatus),
                    ),
                    if (detail.lastPayment!.proofUrl?.isNotEmpty == true)
                      _detailLine('Bukti', detail.lastPayment!.proofUrl!),
                    if (detail.lastPayment!.tenantNote?.isNotEmpty == true)
                      _detailLine(
                        'Catatan penghuni',
                        detail.lastPayment!.tenantNote!,
                      ),
                    if (detail.lastPayment!.rejectionReason?.isNotEmpty == true)
                      _detailLine(
                        'Alasan penolakan',
                        detail.lastPayment!.rejectionReason!,
                      ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  void _showPaymentDetail(Payment payment) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(payment.billTitle ?? 'Detail Pembayaran'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detailLine('Periode', payment.billingPeriod ?? '-'),
                _detailLine('Nominal', formatRupiah(payment.amountPaid)),
                _detailLine(
                  'Tanggal bayar',
                  formatBillDate(payment.paymentDate),
                ),
                _detailLine(
                  'Metode',
                  paymentMethodLabel(payment.paymentMethod),
                ),
                _detailLine(
                  'Status',
                  billStatusLabel(payment.verificationStatus),
                ),
                if (payment.proofUrl?.isNotEmpty == true)
                  _detailLine('Bukti', payment.proofUrl!),
                if (payment.tenantNote?.isNotEmpty == true)
                  _detailLine('Catatan', payment.tenantNote!),
                if (payment.rejectionReason?.isNotEmpty == true)
                  _detailLine('Alasan penolakan', payment.rejectionReason!),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Widget _detailLine(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 125,
          child: Text(
            label,
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
        ),
        Expanded(child: SelectableText(value)),
      ],
    ),
  );

  Widget _errorState(Object error, VoidCallback retry) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        EmptyStateCard(
          icon: Icons.cloud_off_outlined,
          title: 'Tidak dapat memuat data',
          message: _error(error),
          actionLabel: 'Coba lagi',
          onAction: retry,
        ),
      ],
    );
  }

  Widget _periodFilter({
    required String value,
    required ValueChanged<String?> onChanged,
  }) {
    final periods = billPeriodOptions();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        decoration: const InputDecoration(
          labelText: 'Periode tagihan',
          prefixIcon: Icon(Icons.calendar_month_outlined),
        ),
        items: [
          const DropdownMenuItem(value: '', child: Text('Semua periode')),
          ...periods.whereType<String>().map(
            (period) => DropdownMenuItem(value: period, child: Text(period)),
          ),
        ],
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildBills() {
    return FutureBuilder<List<Bill>>(
      future: _billsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _errorState(snapshot.error!, _refreshBills);
        }
        final bills = snapshot.data ?? [];
        return RefreshIndicator(
          onRefresh: _refreshBills,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              _periodFilter(
                value: _billPeriod,
                onChanged: (value) {
                  setState(() {
                    _billPeriod = value ?? '';
                    _billsFuture = _service.getBills(
                      billingPeriod: _billPeriod.isEmpty ? null : _billPeriod,
                    );
                  });
                },
              ),
              if (bills.isEmpty)
                const EmptyStateCard(
                  icon: Icons.receipt_long_outlined,
                  title: 'Belum ada tagihan',
                  message: 'Tagihan dari pemilik kos akan tampil di sini.',
                )
              else
                ...bills.map(_billCard),
            ],
          ),
        );
      },
    );
  }

  Widget _billCard(Bill bill) {
    final canPay = const [
      'unpaid',
      'rejected',
      'overdue',
    ].contains(bill.status);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            ListTile(
              onTap: () => _showBillDetail(bill),
              leading: const CircleAvatar(
                backgroundColor: Color(0x14167D68),
                child: Icon(
                  Icons.receipt_long_outlined,
                  color: AppTheme.primary,
                ),
              ),
              title: Text(
                bill.title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(
                  '${bill.billingPeriod} · Jatuh tempo ${formatBillDate(bill.dueDate)}',
                ),
              ),
              trailing: _StatusBadge(status: bill.status),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      formatRupiah(bill.amount),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.primaryDark,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _showBillDetail(bill),
                    child: const Text('Detail'),
                  ),
                  if (canPay) ...[
                    IconButton(
                      tooltip: 'Ingatkan tagihan',
                      visualDensity: VisualDensity.compact,
                      onPressed: _busy ? null : () => _sendBillReminder(bill),
                      icon: const Icon(Icons.notifications_active_outlined),
                    ),
                    FilledButton.tonal(
                      onPressed: _busy ? null : () => _submitPayment(bill),
                      // Tema memakai lebar penuh, yang tidak bisa dipakai di Row.
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(72, 44),
                      ),
                      child: const Text('Bayar'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistory() {
    return FutureBuilder<List<Payment>>(
      future: _historyFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _errorState(snapshot.error!, _refreshHistory);
        }
        final payments = snapshot.data ?? [];
        return RefreshIndicator(
          onRefresh: _refreshHistory,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              _periodFilter(
                value: _paymentPeriod,
                onChanged: (value) {
                  setState(() {
                    _paymentPeriod = value ?? '';
                    _historyFuture = _service.getPaymentHistory(
                      billingPeriod: _paymentPeriod.isEmpty
                          ? null
                          : _paymentPeriod,
                    );
                  });
                },
              ),
              if (payments.isEmpty)
                const EmptyStateCard(
                  icon: Icons.history_rounded,
                  title: 'Belum ada transaksi',
                  message: 'Riwayat pembayaran Anda akan tampil di sini.',
                )
              else
                ...payments.map(_paymentCard),
            ],
          ),
        );
      },
    );
  }

  Widget _paymentCard(Payment payment) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: () => _showPaymentDetail(payment),
        leading: const CircleAvatar(
          backgroundColor: Color(0x14F2B45A),
          child: Icon(Icons.payments_outlined, color: AppTheme.primary),
        ),
        title: Text(
          payment.billTitle ?? 'Tagihan #${payment.billId}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            '${formatBillDate(payment.paymentDate)} · '
            '${paymentMethodLabel(payment.paymentMethod)} · '
            '${payment.billingPeriod ?? '-'}',
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              formatRupiah(payment.amountPaid),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            _StatusBadge(status: payment.verificationStatus),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tagihan & Pembayaran'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Tagihan Saya'),
              Tab(text: 'Riwayat'),
            ],
          ),
        ),
        body: TabBarView(children: [_buildBills(), _buildHistory()]),
        floatingActionButton: _busy
            ? const FloatingActionButton(
                onPressed: null,
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : null,
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = billStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        billStatusLabel(status),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

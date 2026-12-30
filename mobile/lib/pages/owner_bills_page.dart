import 'package:flutter/material.dart';

import '../models/bill.dart';
import '../services/bill_payment_service.dart';
import '../theme/app_theme.dart';
import '../utils/bill_payment_formatters.dart';
import '../widgets/app_components.dart';
import 'bill_form_dialog.dart';

class OwnerBillsPage extends StatefulWidget {
  const OwnerBillsPage({super.key});

  @override
  State<OwnerBillsPage> createState() => _OwnerBillsPageState();
}

class _OwnerBillsPageState extends State<OwnerBillsPage> {
  final _service = BillPaymentService();
  late Future<List<Bill>> _billsFuture;
  late Future<List<Payment>> _pendingFuture;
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
    _pendingFuture = _service.getPaymentHistory(verificationStatus: 'pending');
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

  Future<void> _refreshPending() async {
    setState(() {
      _pendingFuture = _service.getPaymentHistory(
        verificationStatus: 'pending',
      );
    });
    await _pendingFuture;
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

  Future<void> _openBillForm({Bill? bill}) async {
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BillFormDialog(bill: bill),
    );
    if (body == null || !mounted) return;
    setState(() => _busy = true);
    try {
      if (bill == null) {
        await _service.createBill(body);
      } else {
        await _service.updateBill(bill.id, body);
      }
      if (!mounted) return;
      _showMessage(
        bill == null
            ? 'Tagihan berhasil dibuat'
            : 'Tagihan berhasil diperbarui',
      );
      setState(_reload);
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteBill(Bill bill) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Tagihan'),
        content: Text(
          'Hapus tagihan "${bill.title}"? Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await _service.deleteBill(bill.id);
      if (!mounted) return;
      _showMessage('Tagihan berhasil dihapus');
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

  Future<void> _verifyPayment(Payment payment, String action) async {
    String? rejectionReason;
    if (action == 'reject') {
      final controller = TextEditingController();
      rejectionReason = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Tolak Pembayaran'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Alasan penolakan'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final value = controller.text.trim();
                if (value.isNotEmpty) {
                  Navigator.of(dialogContext).pop(value);
                }
              },
              child: const Text('Tolak'),
            ),
          ],
        ),
      );
      controller.dispose();
      if (rejectionReason == null) return;
    } else {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Setujui Pembayaran'),
          content: const Text('Pastikan detail pembayaran sudah diperiksa.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Setujui'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    if (!mounted) return;
    setState(() => _busy = true);
    try {
      await _service.verifyPayment(
        payment.id,
        action: action,
        rejectionReason: rejectionReason,
      );
      if (!mounted) return;
      _showMessage(
        action == 'approve'
            ? 'Pembayaran berhasil disetujui'
            : 'Pembayaran berhasil ditolak',
      );
      setState(_reload);
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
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
                _detailLine('ID tagihan', payment.billId.toString()),
                if (payment.billingPeriod != null)
                  _detailLine('Periode', payment.billingPeriod!),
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
                  _detailLine('Catatan penghuni', payment.tenantNote!),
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

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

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
                  message: 'Buat tagihan untuk penghuni kos.',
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
    final editable = bill.status == 'unpaid';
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
                  if (editable) ...[
                    IconButton(
                      tooltip: 'Ubah',
                      onPressed: _busy ? null : () => _openBillForm(bill: bill),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Hapus',
                      onPressed: _busy ? null : () => _deleteBill(bill),
                      color: AppTheme.error,
                      icon: const Icon(Icons.delete_outline),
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

  Widget _buildPayments({required bool pending}) {
    final future = pending ? _pendingFuture : _historyFuture;
    final refresh = pending ? _refreshPending : _refreshHistory;
    return FutureBuilder<List<Payment>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _errorState(snapshot.error!, refresh);
        }
        final payments = snapshot.data ?? [];
        return RefreshIndicator(
          onRefresh: refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              if (!pending)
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
                EmptyStateCard(
                  icon: pending
                      ? Icons.hourglass_empty_rounded
                      : Icons.history_rounded,
                  title: pending
                      ? 'Tidak ada pembayaran menunggu'
                      : 'Belum ada transaksi',
                  message: pending
                      ? 'Pembayaran yang perlu diperiksa akan muncul di sini.'
                      : 'Riwayat pembayaran akan muncul di sini.',
                )
              else
                ...payments.map((payment) => _paymentCard(payment, pending)),
            ],
          ),
        );
      },
    );
  }

  Widget _paymentCard(Payment payment, bool pending) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              onTap: () => _showPaymentDetail(payment),
              leading: const CircleAvatar(
                backgroundColor: Color(0x14F2B45A),
                child: Icon(Icons.payments_outlined, color: AppTheme.primary),
              ),
              title: Text(
                payment.billTitle ?? 'Tagihan #${payment.billId}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${payment.billingPeriod ?? '-'} · '
                '${formatBillDate(payment.paymentDate)} · '
                '${paymentMethodLabel(payment.paymentMethod)}',
              ),
              trailing: _StatusBadge(status: payment.verificationStatus),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    formatRupiah(payment.amountPaid),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                TextButton(
                  onPressed: () => _showPaymentDetail(payment),
                  child: const Text('Periksa detail'),
                ),
              ],
            ),
            if (pending)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => _verifyPayment(payment, 'reject'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.error,
                      ),
                      child: const Text('Tolak'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: _busy
                          ? null
                          : () => _verifyPayment(payment, 'approve'),
                      child: const Text('Setujui'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tagihan & Pembayaran'),
          actions: [
            IconButton(
              tooltip: 'Buat tagihan baru',
              onPressed: _busy ? null : () => _openBillForm(),
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Tagihan'),
              Tab(text: 'Menunggu'),
              Tab(text: 'Riwayat'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildBills(),
            _buildPayments(pending: true),
            _buildPayments(pending: false),
          ],
        ),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        billStatusLabel(status),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

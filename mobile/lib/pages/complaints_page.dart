import 'package:flutter/material.dart';

import '../services/complaint_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_components.dart';
import '../widgets/complaint_status.dart';
import 'complaint_detail_page.dart';
import 'complaint_form_dialog.dart';

class ComplaintsPage extends StatefulWidget {
  const ComplaintsPage({super.key, required this.isOwner});

  final bool isOwner;

  @override
  State<ComplaintsPage> createState() => _ComplaintsPageState();
}

class _ComplaintsPageState extends State<ComplaintsPage> {
  List<Map<String, dynamic>> _complaints = [];
  String? _statusFilter;
  String? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final complaints = await ComplaintService.getComplaints();
      if (!mounted) return;
      setState(() => _complaints = complaints);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _create() async {
    final created = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const ComplaintFormDialog(),
    );

    if (created == true && mounted) {
      _showMessage('Keluhan berhasil dikirim');
      await _load();
    }
  }

  Future<void> _showDetail(Map<String, dynamic> complaint) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            ComplaintDetailPage(complaint: complaint, isOwner: widget.isOwner),
      ),
    );

    if (updated == true && mounted) {
      _showMessage('Status keluhan berhasil diperbarui');
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: RefreshIndicator(
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.isOwner ? 'Keluhan penghuni' : 'Keluhan',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    widget.isOwner
                        ? 'Tindak lanjuti laporan dari semua propertimu.'
                        : 'Laporkan masalah kos dan pantau tindak lanjutnya.',
                    style: const TextStyle(color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 20),
                  if (!widget.isOwner) ...[
                    FilledButton.icon(
                      onPressed: _create,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Buat keluhan'),
                    ),
                    const SizedBox(height: 16),
                  ],
                  ..._buildContent(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildContent() {
    if (_isLoading) {
      return const [
        Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }

    if (_error != null) {
      return [
        EmptyStateCard(
          icon: Icons.cloud_off_rounded,
          title: 'Keluhan belum dapat dimuat',
          message: _error!,
          actionLabel: 'Coba lagi',
          onAction: _load,
        ),
      ];
    }

    if (_complaints.isEmpty) {
      return [
        EmptyStateCard(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'Belum ada keluhan',
          message: widget.isOwner
              ? 'Keluhan dari penghuni akan tampil di sini.'
              : 'Keluhan yang kamu kirim akan tampil di sini.',
        ),
      ];
    }

    final visible = _complaints
        .where(
          (item) => _statusFilter == null || item['status'] == _statusFilter,
        )
        .toList();

    return [
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          ChoiceChip(
            label: const Text('Semua'),
            selected: _statusFilter == null,
            onSelected: (_) => setState(() => _statusFilter = null),
          ),
          for (final entry in complaintStatusLabels.entries)
            ChoiceChip(
              label: Text(entry.value),
              selected: _statusFilter == entry.key,
              onSelected: (_) => setState(() => _statusFilter = entry.key),
            ),
        ],
      ),
      const SizedBox(height: 14),
      if (visible.isEmpty)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Tidak ada keluhan dengan status ini.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textSecondary),
          ),
        ),
      for (final complaint in visible)
        _ComplaintTile(
          complaint: complaint,
          isOwner: widget.isOwner,
          onTap: () => _showDetail(complaint),
        ),
    ];
  }
}

class _ComplaintTile extends StatelessWidget {
  const _ComplaintTile({
    required this.complaint,
    required this.isOwner,
    required this.onTap,
  });

  final Map<String, dynamic> complaint;
  final bool isOwner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final location =
        '${complaint['property_name'] ?? '-'} • '
        '${complaint['room_name'] ?? '-'}';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      complaint['title']?.toString() ?? '-',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ComplaintStatusChip(
                    status: complaint['status']?.toString() ?? '-',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                isOwner
                    ? '${complaint['tenant_name'] ?? '-'} • $location'
                    : location,
                style: const TextStyle(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 4),
              Text(
                formatComplaintDate(complaint['created_at']),
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

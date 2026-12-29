import 'package:flutter/material.dart';

import '../services/complaint_service.dart';
import '../theme/app_theme.dart';
import '../widgets/complaint_status.dart';

class ComplaintDetailPage extends StatefulWidget {
  const ComplaintDetailPage({
    super.key,
    required this.complaint,
    required this.isOwner,
  });

  final Map<String, dynamic> complaint;
  final bool isOwner;

  @override
  State<ComplaintDetailPage> createState() => _ComplaintDetailPageState();
}

class _ComplaintDetailPageState extends State<ComplaintDetailPage> {
  late final _responseController = TextEditingController(
    text: widget.complaint['response']?.toString() ?? '',
  );
  bool _isSaving = false;

  String _text(String key) => widget.complaint[key]?.toString() ?? '-';

  @override
  void dispose() {
    _responseController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppTheme.error),
    );
  }

  Future<void> _updateStatus(String status) async {
    final response = _responseController.text.trim();

    if (status == 'ditolak' && response.isEmpty) {
      _showError('Isi tanggapan sebagai alasan penolakan');
      return;
    }

    setState(() => _isSaving = true);

    try {
      await ComplaintService.updateStatus(
        id: _text('id'),
        status: status,
        response: response,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showError(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _text('status');
    final canUpdate =
        widget.isOwner && (status == 'menunggu' || status == 'diproses');
    final response = widget.complaint['response']?.toString() ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Detail keluhan')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ComplaintStatusChip(status: status),
                          const SizedBox(height: 12),
                          Text(
                            _text('title'),
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _text('description'),
                            style: const TextStyle(height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Column(
                      children: [
                        _InfoTile(
                          icon: Icons.door_front_door_outlined,
                          label: 'Kamar',
                          value:
                              '${_text('property_name')} • '
                              '${_text('room_name')}',
                        ),
                        if (widget.isOwner)
                          _InfoTile(
                            icon: Icons.person_outline_rounded,
                            label: 'Penghuni',
                            value:
                                '${_text('tenant_name')} • '
                                '${_text('tenant_phone')}',
                          ),
                        _InfoTile(
                          icon: Icons.schedule_rounded,
                          label: 'Dikirim',
                          value: formatComplaintDate(
                            widget.complaint['created_at'],
                          ),
                        ),
                        _InfoTile(
                          icon: Icons.update_rounded,
                          label: 'Terakhir diperbarui',
                          value: formatComplaintDate(
                            widget.complaint['updated_at'],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (canUpdate) ...[
                    TextField(
                      controller: _responseController,
                      enabled: !_isSaving,
                      maxLength: 2000,
                      minLines: 3,
                      maxLines: 6,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Tanggapan (wajib jika ditolak)',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (status == 'menunggu') ...[
                      FilledButton(
                        onPressed: _isSaving
                            ? null
                            : () => _updateStatus('diproses'),
                        child: const Text('Proses keluhan'),
                      ),
                      const SizedBox(height: 10),
                    ],
                    FilledButton.tonal(
                      onPressed: _isSaving
                          ? null
                          : () => _updateStatus('selesai'),
                      child: const Text('Tandai selesai'),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _isSaving
                          ? null
                          : () => _updateStatus('ditolak'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.error,
                      ),
                      child: const Text('Tolak keluhan'),
                    ),
                  ] else
                    Card(
                      child: _InfoTile(
                        icon: Icons.reply_rounded,
                        label: 'Tanggapan pemilik',
                        value: response.isEmpty
                            ? 'Belum ada tanggapan'
                            : response,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.primary),
      title: Text(label),
      subtitle: Text(value),
    );
  }
}

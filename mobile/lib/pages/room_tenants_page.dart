import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';

class RoomTenantsPage extends StatefulWidget {
  const RoomTenantsPage({
    super.key,
    required this.roomId,
    required this.roomName,
  });

  final String roomId;
  final String roomName;

  @override
  State<RoomTenantsPage> createState() => _RoomTenantsPageState();
}

class _RoomTenantsPageState extends State<RoomTenantsPage> {
  late Future<List<Map<String, dynamic>>> _tenantsFuture;

  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _tenantsFuture = _getTenants();
  }

  Future<String> _getToken() async {
    final token = await AuthService.getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Sesi login berakhir');
    }

    return token;
  }

  Future<List<Map<String, dynamic>>> _getTenants() async {
    final token = await _getToken();

    final response = await ApiService.get(
      '/tenants/room/${widget.roomId}',
      token: token,
    );

    return (response['data'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error.toString().replaceFirst('Exception: ', '')),
        backgroundColor: Colors.red,
      ),
    );
  }

  Future<void> _createInvitation() async {
    setState(() => _isBusy = true);

    try {
      final token = await _getToken();

      final response = await ApiService.post(
        '/tenants/invitations',
        token: token,
        body: {'room_id': int.parse(widget.roomId)},
      );

      final code = response['data']['code'].toString();

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Kode Undangan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Bagikan kode ini kepada calon penghuni. '
                'Kode berlaku selama 24 jam dan hanya dapat digunakan sekali.',
              ),
              const SizedBox(height: 20),
              SelectableText(
                code,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Tutup'),
            ),
            FilledButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: code));

                if (!dialogContext.mounted) return;

                Navigator.of(dialogContext).pop();

                if (!mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Kode undangan berhasil disalin'),
                  ),
                );
              },
              icon: const Icon(Icons.copy),
              label: const Text('Salin Kode'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) _showError(e);
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _checkoutTenant(String tenantId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Checkout Penghuni'),
        content: const Text(
          'Apakah kamu yakin ingin mengakhiri masa tinggal penghuni ini?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Checkout'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isBusy = true);

    try {
      final token = await _getToken();

      await ApiService.put('/tenants/$tenantId/checkout', token: token);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Checkout penghuni berhasil')),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) _showError(e);
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Penghuni')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _tenantsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(snapshot.error.toString()),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _tenantsFuture = _getTenants();
                      });
                    },
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            );
          }

          final tenants = snapshot.data ?? [];

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                widget.roomName,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              FilledButton.icon(
                onPressed: _isBusy ? null : _createInvitation,
                icon: const Icon(Icons.person_add_outlined),
                label: const Text('Buat Kode Undangan'),
              ),

              const SizedBox(height: 24),

              const Text(
                'Daftar Penghuni',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              if (tenants.isEmpty)
                const Center(child: Text('Belum ada penghuni')),

              ...tenants.map((tenant) {
                final isActive = tenant['status'] == 'aktif';

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.person),
                          ),
                          title: Text(tenant['name']?.toString() ?? '-'),
                          subtitle: Text(tenant['email']?.toString() ?? '-'),
                          trailing: Chip(
                            label: Text(isActive ? 'Aktif' : 'Keluar'),
                          ),
                        ),
                        Text('Tanggal masuk: ${tenant['start_date']}'),
                        if (!isActive)
                          Text('Tanggal keluar: ${tenant['end_date'] ?? '-'}'),
                        if (isActive) ...[
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: _isBusy
                                ? null
                                : () =>
                                      _checkoutTenant(tenant['id'].toString()),
                            child: const Text('Checkout Penghuni'),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}

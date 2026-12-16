import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

class TenantResidenceCard extends StatefulWidget {
  const TenantResidenceCard({super.key});

  @override
  State<TenantResidenceCard> createState() => _TenantResidenceCardState();
}

class _TenantResidenceCardState extends State<TenantResidenceCard> {
  late Future<Map<String, dynamic>?> _tenancyFuture;

  bool _isJoining = false;

  @override
  void initState() {
    super.initState();
    _tenancyFuture = _getTenancy();
  }

  Future<String> _getToken() async {
    final token = await AuthService.getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Sesi login berakhir');
    }

    return token;
  }

  Future<Map<String, dynamic>?> _getTenancy() async {
    final token = await _getToken();

    final response = await ApiService.get('/tenants/me', token: token);

    final data = response['data'];

    if (data == null) return null;

    return Map<String, dynamic>.from(data as Map);
  }

  void _refresh() {
    setState(() {
      _tenancyFuture = _getTenancy();
    });
  }

  String _formatPrice(dynamic value) {
    final price = double.tryParse(value.toString());

    if (price == null) return '-';

    final parts = price.toStringAsFixed(2).split('.');

    final amount = parts[0].replaceAll(RegExp(r'\B(?=(\d{3})+(?!\d))'), '.');

    final decimal = parts[1] == '00' ? '' : ',${parts[1]}';

    return 'Rp $amount$decimal / bulan';
  }

  Future<void> _joinRoom() async {
    final formKey = GlobalKey<FormState>();
    String code = '';

    final invitationCode = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Gabung Kos'),
        content: Form(
          key: formKey,
          child: TextFormField(
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(
              labelText: 'Kode undangan',
              prefixIcon: Icon(Icons.vpn_key_outlined),
            ),
            onChanged: (value) => code = value,
            validator: (value) {
              final input = value?.trim() ?? '';

              if (!RegExp(r'^[A-Za-z0-9_-]{22}$').hasMatch(input)) {
                return 'Format kode undangan tidak valid';
              }

              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(dialogContext).pop(code.trim());
              }
            },
            child: const Text('Gabung'),
          ),
        ],
      ),
    );

    if (invitationCode == null || !mounted) return;

    setState(() => _isJoining = true);

    try {
      final token = await _getToken();

      await ApiService.post(
        '/tenants/join',
        token: token,
        body: {'code': invitationCode},
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Berhasil terhubung dengan kamar kos')),
      );

      _refresh();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isJoining = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _tenancyFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(snapshot.error.toString()),
                  TextButton(
                    onPressed: _refresh,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        final tenancy = snapshot.data;

        if (tenancy == null) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.home_work_outlined,
                    size: 48,
                    color: AppTheme.primary,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Belum terhubung ke kos',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Masukkan kode undangan dari pemilik kos.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _isJoining ? null : _joinRoom,
                    icon: const Icon(Icons.key_rounded),
                    label: Text(
                      _isJoining ? 'Memproses...' : 'Masukkan Kode Undangan',
                    ),
                  ),
                  TextButton(
                    onPressed: _isJoining ? null : _refresh,
                    child: const Text('Muat ulang'),
                  ),
                ],
              ),
            ),
          );
        }

        return Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.home_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Tempat tinggalmu',
                      style: TextStyle(color: Colors.white70),
                    ),
                    Text(
                      tenancy['property_name'].toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      tenancy['room_name'].toString(),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.location_on_outlined),
                title: const Text('Alamat kos'),
                subtitle: Text(tenancy['property_address']?.toString() ?? '-'),
              ),
              ListTile(
                leading: const Icon(Icons.payments_outlined),
                title: const Text('Harga kamar'),
                subtitle: Text(_formatPrice(tenancy['price'])),
              ),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Pemilik kos'),
                subtitle: Text(tenancy['owner_name']?.toString() ?? '-'),
              ),
              ListTile(
                leading: const Icon(Icons.phone_outlined),
                title: const Text('Kontak pemilik'),
                subtitle: Text(tenancy['owner_phone']?.toString() ?? '-'),
              ),
              ListTile(
                leading: const Icon(Icons.calendar_today_outlined),
                title: const Text('Tanggal masuk'),
                subtitle: Text(tenancy['start_date']?.toString() ?? '-'),
              ),
              TextButton.icon(
                onPressed: _refresh,
                icon: const Icon(Icons.refresh),
                label: const Text('Muat ulang'),
              ),
            ],
          ),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'room_form_dialog.dart';
import 'room_tenants_page.dart';

class RoomDetailPage extends StatefulWidget {
  const RoomDetailPage({super.key, required this.roomId});

  final String roomId;

  @override
  State<RoomDetailPage> createState() => _RoomDetailPageState();
}

class _RoomDetailPageState extends State<RoomDetailPage> {
  late Future<Map<String, dynamic>> _roomFuture;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _roomFuture = _getRoom();
  }

  Future<Map<String, dynamic>> _getRoom() async {
    final token = await AuthService.getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Sesi login berakhir');
    }

    final response = await ApiService.get(
      '/rooms/${widget.roomId}',
      token: token,
    );

    return Map<String, dynamic>.from(response['data'] as Map);
  }

  Future<void> _showTenants(Map<String, dynamic> room) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RoomTenantsPage(
          roomId: widget.roomId,
          roomName: room['room_name']?.toString() ?? 'Kamar',
        ),
      ),
    );

    if (updated == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _deleteRoom() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Kamar'),
        content: const Text(
          'Apakah kamu yakin ingin menghapus kamar ini? '
          'Data yang dihapus tidak dapat dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(false);
            },
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.of(dialogContext).pop(true);
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);

    try {
      final token = await AuthService.getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Sesi login berakhir');
      }

      await ApiService.delete('/rooms/${widget.roomId}', token: token);

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Kamar berhasil dihapus')));

      Navigator.of(context).pop(true);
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
        setState(() => _isDeleting = false);
      }
    }
  }

  Future<void> _editRoom(Map<String, dynamic> room) async {
    final updated = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RoomFormDialog(
        room: room,
        onSubmit: (body) async {
          final unchanged =
              body['room_name'] == room['room_name'] &&
              (body['room_type'] ?? '') == (room['room_type'] ?? '') &&
              body['price'] == double.tryParse(room['price'].toString()) &&
              body['capacity'] == int.tryParse(room['capacity'].toString()) &&
              body['status'] == room['status'] &&
              (body['description'] ?? '') == (room['description'] ?? '');

          if (unchanged) return;

          final token = await AuthService.getToken();

          if (token == null || token.isEmpty) {
            throw Exception('Sesi login berakhir');
          }

          await ApiService.put(
            '/rooms/${widget.roomId}',
            token: token,
            body: body,
          );
        },
      ),
    );

    if (updated == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  String _formatPrice(dynamic value) {
    final price = double.tryParse(value.toString());

    if (price == null) return '-';

    final parts = price.toStringAsFixed(2).split('.');
    final amount = parts[0].replaceAll(RegExp(r'\B(?=(\d{3})+(?!\d))'), '.');

    final decimal = parts[1] == '00' ? '' : ',${parts[1]}';

    return 'Rp $amount$decimal / bulan';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Kamar')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _roomFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    snapshot.error.toString().replaceFirst('Exception: ', ''),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _roomFuture = _getRoom();
                      });
                    },
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            );
          }

          final room = snapshot.data!;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(
                          Icons.door_front_door_outlined,
                          size: 64,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          room['room_name']?.toString() ?? 'Kamar',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(_formatPrice(room['price'])),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.category_outlined),
                        title: const Text('Tipe kamar'),
                        subtitle: Text(room['room_type']?.toString() ?? '-'),
                      ),
                      const Divider(),

                      ListTile(
                        leading: const Icon(Icons.people_outline),
                        title: const Text('Kapasitas'),
                        subtitle: Text('${room['capacity'] ?? '-'} orang'),
                      ),
                      const Divider(),

                      ListTile(
                        leading: const Icon(Icons.info_outline),
                        title: const Text('Status'),
                        subtitle: Text(room['status']?.toString() ?? '-'),
                      ),
                      const Divider(),

                      ListTile(
                        leading: const Icon(Icons.description_outlined),
                        title: const Text('Deskripsi'),
                        subtitle: Text(room['description']?.toString() ?? '-'),
                      ),
                      const SizedBox(height: 24),

                      FilledButton.icon(
                        onPressed: _isDeleting
                            ? null
                            : () => _showTenants(room),
                        icon: const Icon(Icons.people_outline),
                        label: const Text('Kelola Penghuni'),
                      ),

                      const SizedBox(height: 12),

                      FilledButton.icon(
                        onPressed: _isDeleting ? null : () => _editRoom(room),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit Kamar'),
                      ),

                      const SizedBox(height: 12),

                      OutlinedButton.icon(
                        onPressed: _isDeleting ? null : _deleteRoom,
                        icon: const Icon(Icons.delete_outline),
                        label: Text(
                          _isDeleting ? 'Menghapus...' : 'Hapus Kamar',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

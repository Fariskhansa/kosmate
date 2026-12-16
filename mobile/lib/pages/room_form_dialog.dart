import 'package:flutter/material.dart';

class RoomFormDialog extends StatefulWidget {
  const RoomFormDialog({super.key, this.room, required this.onSubmit});

  final Map<String, dynamic>? room;
  final Future<void> Function(Map<String, dynamic> body) onSubmit;

  @override
  State<RoomFormDialog> createState() => _RoomFormDialogState();
}

class _RoomFormDialogState extends State<RoomFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, dynamic> _body = {};

  bool _isSaving = false;
  String? _errorMessage;

  late String _status = widget.room?['status']?.toString() ?? 'tersedia';

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    _formKey.currentState!.save();
    _body['status'] = _status;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await widget.onSubmit(_body);

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.room == null ? 'Tambah Kamar' : 'Edit Kamar'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: widget.room?['room_name']?.toString(),
                  maxLength: 100,
                  decoration: const InputDecoration(labelText: 'Nama kamar'),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nama kamar wajib diisi';
                    }
                    return null;
                  },
                  onSaved: (value) {
                    _body['room_name'] = value!.trim();
                  },
                ),
                const SizedBox(height: 12),

                TextFormField(
                  initialValue: widget.room?['room_type']?.toString(),
                  maxLength: 100,
                  decoration: const InputDecoration(labelText: 'Tipe kamar'),
                  onSaved: (value) {
                    _body['room_type'] = value?.trim();
                  },
                ),
                const SizedBox(height: 12),

                TextFormField(
                  initialValue: widget.room?['price']?.toString(),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Harga per bulan',
                    prefixText: 'Rp ',
                  ),
                  validator: (value) {
                    final price = value?.trim() ?? '';

                    if (!RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(price)) {
                      return 'Masukkan harga yang valid';
                    }

                    return null;
                  },
                  onSaved: (value) {
                    _body['price'] = double.parse(value!.trim());
                  },
                ),
                const SizedBox(height: 12),

                TextFormField(
                  initialValue: widget.room?['capacity']?.toString() ?? '1',
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Kapasitas penghuni',
                  ),
                  validator: (value) {
                    final capacity = int.tryParse(value?.trim() ?? '');

                    if (capacity == null ||
                        capacity < 1 ||
                        capacity > 4294967295) {
                      return 'Kapasitas tidak valid';
                    }

                    return null;
                  },
                  onSaved: (value) {
                    _body['capacity'] = int.parse(value!.trim());
                  },
                ),
                const SizedBox(height: 12),

                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Status kamar'),
                  items: const [
                    DropdownMenuItem(
                      value: 'tersedia',
                      child: Text('Tersedia'),
                    ),
                    DropdownMenuItem(value: 'terisi', child: Text('Terisi')),
                    DropdownMenuItem(
                      value: 'perbaikan',
                      child: Text('Perbaikan'),
                    ),
                  ],
                  onChanged: _isSaving
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _status = value);
                          }
                        },
                ),
                const SizedBox(height: 12),

                TextFormField(
                  initialValue: widget.room?['description']?.toString(),
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Deskripsi'),
                  onSaved: (value) {
                    _body['description'] = value?.trim();
                  },
                ),

                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: Text(_isSaving ? 'Menyimpan...' : 'Simpan'),
        ),
      ],
    );
  }
}

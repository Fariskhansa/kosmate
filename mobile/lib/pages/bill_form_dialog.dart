import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/bill.dart';
import '../services/bill_payment_service.dart';

class BillFormDialog extends StatefulWidget {
  const BillFormDialog({super.key, this.bill});

  final Bill? bill;

  @override
  State<BillFormDialog> createState() => _BillFormDialogState();
}

class _BillFormDialogState extends State<BillFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _service = BillPaymentService();
  final _titleController = TextEditingController();
  final _periodController = TextEditingController();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();

  List<Map<String, dynamic>> _properties = [];
  List<Map<String, dynamic>> _rooms = [];
  List<Map<String, dynamic>> _tenants = [];
  String? _propertyId;
  String? _roomId;
  String? _tenantId;
  String _dueDate = '';
  String? _loadError;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final bill = widget.bill;
    if (bill != null) {
      _titleController.text = bill.title;
      _periodController.text = bill.billingPeriod;
      _amountController.text = bill.amount.toString();
      _notesController.text = bill.notes ?? '';
      _dueDate = bill.dueDate;
      _propertyId = bill.propertyId.toString();
      _roomId = bill.roomId.toString();
      _tenantId = bill.tenantId.toString();
    }
    _loadOptions();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _periodController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    try {
      final properties = await _service.getProperties();
      if (!mounted) return;
      setState(() {
        _properties = properties;
        if (_propertyId != null &&
            !properties.any((item) => item['id'].toString() == _propertyId)) {
          _propertyId = null;
          _roomId = null;
          _tenantId = null;
        }
      });
      if (_propertyId != null) {
        await _loadRooms(_propertyId!, selectExisting: true);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadError = _errorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadRooms(
    String propertyId, {
    bool selectExisting = false,
  }) async {
    setState(() {
      _rooms = [];
      _tenants = [];
      if (!selectExisting) {
        _roomId = null;
        _tenantId = null;
      }
    });
    try {
      final rooms = await _service.getRooms(int.parse(propertyId));
      if (!mounted || propertyId != _propertyId) return;
      setState(() {
        _rooms = rooms;
        if (_roomId != null &&
            !rooms.any((item) => item['id'].toString() == _roomId)) {
          _roomId = null;
          _tenantId = null;
        }
      });
      if (_roomId != null) {
        await _loadTenants(_roomId!, selectExisting: selectExisting);
      }
    } catch (error) {
      if (mounted) setState(() => _loadError = _errorMessage(error));
    }
  }

  Future<void> _loadTenants(
    String roomId, {
    bool selectExisting = false,
  }) async {
    setState(() {
      _tenants = [];
      if (!selectExisting) _tenantId = null;
    });
    try {
      final tenants = await _service.getTenants(int.parse(roomId));
      if (!mounted || roomId != _roomId) return;
      setState(() {
        _tenants = tenants
            .where((tenant) => tenant['status'] == 'aktif')
            .toList();
        if (_tenantId != null &&
            !_tenants.any((item) => item['id'].toString() == _tenantId)) {
          _tenantId = null;
        }
      });
    } catch (error) {
      if (mounted) setState(() => _loadError = _errorMessage(error));
    }
  }

  Future<void> _pickDueDate() async {
    final initialDate = DateTime.tryParse(_dueDate) ?? DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected == null) return;
    setState(() {
      _dueDate =
          '${selected.year.toString().padLeft(4, '0')}-'
          '${selected.month.toString().padLeft(2, '0')}-'
          '${selected.day.toString().padLeft(2, '0')}';
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    Navigator.of(context).pop({
      'property_id': int.parse(_propertyId!),
      'room_id': int.parse(_roomId!),
      'tenant_id': int.parse(_tenantId!),
      'title': _titleController.text.trim(),
      'billing_period': _periodController.text.trim(),
      'amount': num.parse(_amountController.text.trim()),
      'due_date': _dueDate,
      'notes': _notesController.text.trim(),
    });
  }

  String _errorMessage(Object error) =>
      error.toString().replaceFirst('Exception: ', '');

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.bill != null;
    return AlertDialog(
      title: Text(isEditing ? 'Ubah Tagihan' : 'Buat Tagihan Baru'),
      content: SizedBox(
        width: 440,
        child: _loading
            ? const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              )
            : _loadError != null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_loadError!),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _loadError = null;
                        _loading = true;
                      });
                      _loadOptions();
                    },
                    child: const Text('Coba lagi'),
                  ),
                ],
              )
            : Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _propertyId,
                        decoration: const InputDecoration(
                          labelText: 'Properti',
                        ),
                        items: _properties
                            .map(
                              (item) => DropdownMenuItem(
                                value: item['id'].toString(),
                                child: Text(item['name']?.toString() ?? '-'),
                              ),
                            )
                            .toList(),
                        validator: (value) =>
                            value == null ? 'Pilih properti' : null,
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            _propertyId = value;
                            _loadError = null;
                          });
                          _loadRooms(value);
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        key: ValueKey('room-$_propertyId-$_roomId'),
                        initialValue:
                            _rooms.any(
                              (item) => item['id'].toString() == _roomId,
                            )
                            ? _roomId
                            : null,
                        decoration: const InputDecoration(labelText: 'Kamar'),
                        items: _rooms
                            .map(
                              (item) => DropdownMenuItem(
                                value: item['id'].toString(),
                                child: Text(
                                  item['room_name']?.toString() ?? '-',
                                ),
                              ),
                            )
                            .toList(),
                        validator: (value) =>
                            value == null ? 'Pilih kamar' : null,
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() => _roomId = value);
                          _loadTenants(value);
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        key: ValueKey('tenant-$_roomId-$_tenantId'),
                        initialValue:
                            _tenants.any(
                              (item) => item['id'].toString() == _tenantId,
                            )
                            ? _tenantId
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'Penghuni aktif',
                        ),
                        items: _tenants
                            .map(
                              (item) => DropdownMenuItem(
                                value: item['id'].toString(),
                                child: Text(item['name']?.toString() ?? '-'),
                              ),
                            )
                            .toList(),
                        validator: (value) =>
                            value == null ? 'Pilih penghuni aktif' : null,
                        onChanged: (value) => setState(() => _tenantId = value),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          labelText: 'Judul tagihan',
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Judul wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _periodController,
                        decoration: const InputDecoration(
                          labelText: 'Periode tagihan',
                          hintText: 'YYYY-MM',
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9-]')),
                          LengthLimitingTextInputFormatter(7),
                        ],
                        validator: (value) {
                          if (value == null ||
                              !RegExp(r'^\d{4}-(0[1-9]|1[0-2])$')
                                  .hasMatch(value.trim())) {
                            return 'Gunakan format YYYY-MM';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _amountController,
                        decoration: const InputDecoration(
                          labelText: 'Nominal (Rp)',
                          prefixText: 'Rp ',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (value) {
                          final amount = num.tryParse(value?.trim() ?? '');
                          return amount == null || amount <= 0
                              ? 'Nominal harus lebih dari nol'
                              : null;
                        },
                      ),
                      const SizedBox(height: 12),
                      FormField<String>(
                        initialValue: _dueDate,
                        validator: (_) => _dueDate.isEmpty
                            ? 'Pilih tanggal jatuh tempo'
                            : null,
                        builder: (field) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InkWell(
                              onTap: _pickDueDate,
                              child: InputDecorator(
                                decoration: InputDecoration(
                                  labelText: 'Tanggal jatuh tempo',
                                  errorText: field.errorText,
                                  suffixIcon: const Icon(
                                    Icons.calendar_today_outlined,
                                  ),
                                ),
                                child: Text(
                                  _dueDate.isEmpty ? 'Pilih tanggal' : _dueDate,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _notesController,
                        decoration: const InputDecoration(
                          labelText: 'Catatan (opsional)',
                        ),
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _loading || _loadError != null || _saving ? null : _save,
          child: Text(isEditing ? 'Simpan Perubahan' : 'Buat Tagihan'),
        ),
      ],
    );
  }
}

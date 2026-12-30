import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/bill.dart';
import '../utils/bill_payment_formatters.dart';

class PaymentFormDialog extends StatefulWidget {
  const PaymentFormDialog({super.key, required this.bill});

  final Bill bill;

  @override
  State<PaymentFormDialog> createState() => _PaymentFormDialogState();
}

class _PaymentFormDialogState extends State<PaymentFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  final _proofController = TextEditingController();
  final _noteController = TextEditingController();
  String _paymentDate = '';
  String _paymentMethod = 'transfer_bank';

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: widget.bill.amount.toString(),
    );
    final now = DateTime.now().toUtc();
    _paymentDate =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _amountController.dispose();
    _proofController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final current = DateTime.tryParse(_paymentDate) ?? DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected == null) return;
    setState(() {
      _paymentDate =
          '${selected.year.toString().padLeft(4, '0')}-'
          '${selected.month.toString().padLeft(2, '0')}-'
          '${selected.day.toString().padLeft(2, '0')}';
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final proof = _proofController.text.trim();
    Navigator.of(context).pop({
      'bill_id': widget.bill.id,
      'amount_paid': num.parse(_amountController.text.trim()),
      'payment_method': _paymentMethod,
      'payment_date': _paymentDate,
      if (proof.isNotEmpty) 'proof_image': proof,
      if (_noteController.text.trim().isNotEmpty)
        'tenant_note': _noteController.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Konfirmasi Pembayaran'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${widget.bill.title} · ${widget.bill.billingPeriod}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Nominal tagihan: ${formatRupiah(widget.bill.amount)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _amountController,
                  decoration: const InputDecoration(
                    labelText: 'Nominal pembayaran',
                    prefixText: 'Rp ',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    final amount = num.tryParse(value?.trim() ?? '');
                    if (amount == null || amount <= 0) {
                      return 'Nominal harus lebih dari nol';
                    }
                    if (amount != widget.bill.amount) {
                      return 'Nominal harus sama dengan tagihan';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _paymentMethod,
                  decoration: const InputDecoration(
                    labelText: 'Metode pembayaran',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'transfer_bank',
                      child: Text('Transfer Bank'),
                    ),
                    DropdownMenuItem(value: 'ewallet', child: Text('E-Wallet')),
                    DropdownMenuItem(value: 'cash', child: Text('Tunai')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _paymentMethod = value);
                  },
                ),
                const SizedBox(height: 12),
                FormField<String>(
                  initialValue: _paymentDate,
                  builder: (field) => InkWell(
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Tanggal pembayaran',
                        suffixIcon: Icon(Icons.calendar_today_outlined),
                      ),
                      child: Text(_paymentDate),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _proofController,
                  decoration: const InputDecoration(
                    labelText: 'URL/catatan bukti (opsional)',
                    hintText: 'https://...',
                  ),
                  keyboardType: TextInputType.url,
                  inputFormatters: [LengthLimitingTextInputFormatter(2048)],
                ),
                const SizedBox(height: 6),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Bukti dicatat sebagai teks/URL. Unggah file belum didukung.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _noteController,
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
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Kirim Konfirmasi')),
      ],
    );
  }
}

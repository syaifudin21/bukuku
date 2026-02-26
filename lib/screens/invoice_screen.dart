// lib/screens/invoice_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../services/app_provider.dart';
import '../services/pdf_service.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';
import 'quotation_screen.dart';

// =================== INVOICE LIST ===================
class InvoiceScreen extends StatefulWidget {
  const InvoiceScreen({super.key});
  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> {
  InvoiceStatus? _filterStatus;
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    var list = provider.invoices.where((inv) {
      final matchSearch =
          inv.customerName.toLowerCase().contains(_search.toLowerCase()) ||
              inv.number.toLowerCase().contains(_search.toLowerCase());
      final matchStatus = _filterStatus == null ||
          inv.computedStatus == _filterStatus;
      return matchSearch && matchStatus;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Invoice'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _openForm(context),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Cari invoice...',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      StatusFilterChip(
                        label: 'Semua',
                        selected: _filterStatus == null,
                        onTap: () => setState(() => _filterStatus = null),
                      ),
                      ...InvoiceStatus.values.map((s) => StatusFilterChip(
                            label: s.label,
                            selected: _filterStatus == s,
                            onTap: () => setState(() => _filterStatus = s),
                            color: invoiceStatusColor(s),
                          )),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'Belum ada invoice',
                    subtitle: 'Tap tombol + untuk membuat invoice baru',
                    buttonLabel: 'Buat Invoice',
                    onButton: () => _openForm(context),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: list.length,
                    itemBuilder: (ctx, i) => _InvoiceCard(invoice: list[i]),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Invoice Baru'),
      ),
    );
  }

  void _openForm(BuildContext context, {InvoiceModel? existing}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InvoiceFormScreen(existing: existing),
      ),
    );
  }
}

// ---- Invoice Card ----
class _InvoiceCard extends StatelessWidget {
  final InvoiceModel invoice;
  const _InvoiceCard({required this.invoice});

  @override
  Widget build(BuildContext context) {
    final inv = invoice;
    final status = inv.computedStatus;
    final isOverdue = status == InvoiceStatus.overdue;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isOverdue ? AppColors.error.withOpacity(0.3) : AppColors.border,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => InvoiceDetailScreen(invoiceId: inv.id),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(inv.number,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 12)),
                  InvoiceStatusBadge(status: status),
                ],
              ),
              const SizedBox(height: 8),
              Text(inv.customerName,
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Jatuh Tempo: ${formatDate(inv.dueDate)}',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontSize: 12,
                              color: isOverdue ? AppColors.error : null)),
                      if (inv.totalPaid > 0 && status != InvoiceStatus.paid)
                        Text('Terbayar: ${formatCurrency(inv.totalPaid)}',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontSize: 11, color: AppColors.success)),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(formatCurrency(inv.total),
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: AppColors.primary)),
                      if (status != InvoiceStatus.paid && inv.remaining > 0)
                        Text('Sisa: ${formatCurrency(inv.remaining)}',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontSize: 11, color: AppColors.error)),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =================== INVOICE DETAIL ===================
class InvoiceDetailScreen extends StatelessWidget {
  final String invoiceId;
  const InvoiceDetailScreen({super.key, required this.invoiceId});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final inv = provider.invoices.firstWhere((x) => x.id == invoiceId,
        orElse: () => throw Exception('Not found'));
    final status = inv.computedStatus;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(inv.number),
        actions: [
          PopupMenuButton<String>(
            onSelected: (val) async {
              if (val == 'edit') {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => InvoiceFormScreen(existing: inv)));
              } else if (val == 'pdf') {
                _exportPdf(context, inv, provider);
              } else if (val == 'payment') {
                _addPayment(context, inv, provider);
              } else if (val == 'delete') {
                _delete(context, inv, provider);
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              const PopupMenuItem(value: 'pdf', child: Text('Export PDF')),
              if (status != InvoiceStatus.paid &&
                  status != InvoiceStatus.cancelled)
                const PopupMenuItem(
                    value: 'payment', child: Text('Catat Pembayaran')),
              const PopupMenuItem(
                  value: 'delete',
                  child: Text('Hapus', style: TextStyle(color: Colors.red))),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InvoiceStatusBadge(status: status),
            const SizedBox(height: 16),
            InfoCard(children: [
              InfoRow(label: 'No. Invoice', value: inv.number),
              InfoRow(label: 'Pelanggan', value: inv.customerName),
              if (inv.customerAddress.isNotEmpty)
                InfoRow(label: 'Alamat', value: inv.customerAddress),
              InfoRow(label: 'Tanggal', value: formatDate(inv.date)),
              InfoRow(label: 'Jatuh Tempo', value: formatDate(inv.dueDate)),
              if (inv.fromQuotationId != null)
                const InfoRow(label: 'Dari Penawaran', value: 'Ya'),
              if (inv.notes.isNotEmpty)
                InfoRow(label: 'Catatan', value: inv.notes),
            ]),
            const SizedBox(height: 16),
            Text('Daftar Item', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            ItemsTable(
                items: inv.items,
                subtotal: inv.subtotal,
                tax: inv.taxAmount,
                taxPercent: inv.taxPercent,
                total: inv.total),
            const SizedBox(height: 16),

            // Payment Summary
            Text('Rekap Pembayaran', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            _PaymentSummaryCard(invoice: inv),
            const SizedBox(height: 24),

            // Add Payment Button
            if (status != InvoiceStatus.paid &&
                status != InvoiceStatus.cancelled)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _addPayment(context, inv, provider),
                  icon: const Icon(Icons.payment),
                  label: const Text('Catat Pembayaran'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportPdf(
      BuildContext context, InvoiceModel inv, AppProvider provider) async {
    try {
      final file = await PdfService.generateInvoicePdf(inv, provider.currentUser!);
      await PdfService.sharePdf(file);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _addPayment(
      BuildContext context, InvoiceModel inv, AppProvider provider) async {
    final amountCtrl = TextEditingController();
    String method = 'Transfer';
    final notesCtrl = TextEditingController();
    DateTime payDate = DateTime.now();
    bool isValid = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Catat Pembayaran',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text('Sisa tagihan: ${formatCurrency(inv.remaining)}',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: AppColors.error)),
              const SizedBox(height: 16),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Jumlah Pembayaran',
                  prefixText: 'Rp ',
                  errorText: !isValid && amountCtrl.text.isNotEmpty ? 'Jumlah tidak valid' : null,
                  suffixIcon: TextButton(
                    onPressed: () {
                      amountCtrl.text = inv.remaining.toInt().toString();
                      setState(() => isValid = true);
                    },
                    child: const Text('Lunas', style: TextStyle(fontSize: 12)),
                  ),
                ),
                onChanged: (value) {
                  final amount = double.tryParse(value) ?? 0;
                  setState(() => isValid = amount > 0 && amount <= inv.remaining);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: method,
                decoration: const InputDecoration(labelText: 'Metode'),
                items: ['Transfer', 'Cash', 'QRIS', 'Cek', 'Lainnya']
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (v) => setState(() => method = v ?? 'Transfer'),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: payDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 1)),
                  );
                  if (picked != null) setState(() => payDate = picked);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined,
                          color: AppColors.textSecondary, size: 18),
                      const SizedBox(width: 10),
                      Text('Tanggal: ${formatDate(payDate)}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isValid
                      ? () async {
                          final amount = double.tryParse(amountCtrl.text) ?? 0;
                          if (amount <= 0) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(content: Text('Masukkan jumlah pembayaran yang valid')),
                            );
                            return;
                          }
                          if (amount > inv.remaining) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(content: Text('Jumlah pembayaran tidak boleh melebihi sisa tagihan')),
                            );
                            return;
                          }
                          final payment = PaymentRecord(
                            id: const Uuid().v4(),
                            amount: amount,
                            date: payDate,
                            method: method,
                            notes: notesCtrl.text,
                          );
                          await provider.addPayment(inv, payment);
                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(content: Text('Pembayaran berhasil disimpan')),
                            );
                          }
                        }
                      : null,
                  child: const Text('Simpan Pembayaran'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _delete(
      BuildContext context, InvoiceModel inv, AppProvider provider) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus Invoice'),
        content: Text('Hapus invoice ${inv.number}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await provider.deleteInvoice(inv.id);
      if (context.mounted) Navigator.pop(context);
    }
  }
}

class _PaymentSummaryCard extends StatelessWidget {
  final InvoiceModel invoice;
  const _PaymentSummaryCard({required this.invoice});

  @override
  Widget build(BuildContext context) {
    final inv = invoice;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          if (inv.payments.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Belum ada pembayaran',
                  style: TextStyle(color: AppColors.textSecondary)),
            )
          else
            ...inv.payments.map((p) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: const BoxDecoration(
                      border: Border(
                          bottom: BorderSide(color: AppColors.divider))),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.success.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.check_circle_outline,
                            color: AppColors.success, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.method,
                                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    fontWeight: FontWeight.w600)),
                            Text(formatDate(p.date),
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12)),
                            if (p.notes.isNotEmpty)
                              Text(p.notes,
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11)),
                          ],
                        ),
                      ),
                      Text(formatCurrency(p.amount),
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: AppColors.success,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                )),
          // Summary row
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TotalRow('Total Invoice', inv.total),
                TotalRow('Terbayar', inv.totalPaid),
                const Divider(),
                TotalRow('Sisa Tagihan', inv.remaining,
                    bold: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =================== INVOICE FORM ===================
class InvoiceFormScreen extends StatefulWidget {
  final InvoiceModel? existing;
  const InvoiceFormScreen({super.key, this.existing});

  @override
  State<InvoiceFormScreen> createState() => _InvoiceFormScreenState();
}

class _InvoiceFormScreenState extends State<InvoiceFormScreen> {
  final _formKey = GlobalKey<FormState>();

  CustomerModel? _selectedCustomer;
  DateTime _dueDate = DateTime.now().add(const Duration(days: 14));
  final _notesCtrl = TextEditingController();
  double _taxPercent = 11;
  List<LineItem> _items = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      final inv = widget.existing!;
      _dueDate = inv.dueDate;
      _notesCtrl.text = inv.notes;
      _taxPercent = inv.taxPercent;
      _items = List.from(inv.items);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final customers = context.read<AppProvider>().customers;
        final customer = customers.where((c) => c.id == inv.customerId).firstOrNull;
        if (customer != null) setState(() => _selectedCustomer = customer);
      });
    } else {
      _items.add(LineItem(description: '', quantity: 1, unitPrice: 0));
    }
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  double get _subtotal => _items.fold(0, (s, i) => s + i.subtotal);
  double get _tax => _subtotal * _taxPercent / 100;
  double get _total => _subtotal + _tax;

  Future<void> _submit() async {
    if (_selectedCustomer == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Pilih pelanggan dulu')));
      return;
    }
    setState(() => _loading = true);
    final provider = context.read<AppProvider>();
    try {
      if (widget.existing != null) {
        final inv = widget.existing!;
        inv.customerId = _selectedCustomer!.id;
        inv.customerName = _selectedCustomer!.name;
        inv.items = _items;
        inv.dueDate = _dueDate;
        inv.notes = _notesCtrl.text;
        inv.taxPercent = _taxPercent;
        await provider.updateInvoice(inv);
      } else {
        await provider.addInvoice(
          customerId: _selectedCustomer!.id,
          customerName: _selectedCustomer!.name,
          items: _items,
          dueDate: _dueDate,
          notes: _notesCtrl.text,
          taxPercent: _taxPercent,
        );
      }
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Buat Invoice' : 'Edit Invoice'),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FieldLabel(text: 'Pelanggan', required: true),
              CustomerPicker(
                customers: provider.customers,
                selected: _selectedCustomer,
                onChanged: (c) => setState(() => _selectedCustomer = c),
              ),
              const SizedBox(height: 16),
              const FieldLabel(text: 'Jatuh Tempo'),
              DatePicker(
                date: _dueDate,
                onChanged: (d) => setState(() => _dueDate = d),
              ),
              const SizedBox(height: 16),
              const FieldLabel(text: 'PPN (%)'),
              DropdownButtonFormField<double>(
                value: _taxPercent,
                decoration: const InputDecoration(),
                items: [0, 10, 11, 12]
                    .map((v) => DropdownMenuItem(
                          value: v.toDouble(),
                          child: Text('$v%'),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _taxPercent = v ?? 11),
              ),
              const SizedBox(height: 20),
              SectionHeader(
                title: 'Item / Produk',
                trailing: TextButton.icon(
                  onPressed: () => setState(() => _items.add(
                      LineItem(description: '', quantity: 1, unitPrice: 0))),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Tambah'),
                ),
              ),
              const SizedBox(height: 12),
              ..._items.asMap().entries.map((e) => ItemRow(
                    index: e.key,
                    item: e.value,
                    onChanged: (item) =>
                        setState(() => _items[e.key] = item),
                    onDelete: () =>
                        setState(() => _items.removeAt(e.key)),
                  )),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    TotalRow('Subtotal', _subtotal),
                    TotalRow('PPN ${_taxPercent.toStringAsFixed(0)}%', _tax),
                    const Divider(),
                    TotalRow('Total', _total, bold: true),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const FieldLabel(text: 'Catatan'),
              TextFormField(
                controller: _notesCtrl,
                maxLines: 3,
                decoration: const InputDecoration(hintText: 'Catatan tambahan...'),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : Text(widget.existing == null
                          ? 'Simpan Invoice'
                          : 'Update Invoice'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// lib/screens/quotation_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../services/app_provider.dart';
import '../services/pdf_service.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';
import 'invoice_screen.dart';

// =================== QUOTATION LIST ===================
class QuotationScreen extends StatefulWidget {
  const QuotationScreen({super.key});
  @override
  State<QuotationScreen> createState() => _QuotationScreenState();
}

class _QuotationScreenState extends State<QuotationScreen> {
  QuotationStatus? _filterStatus;
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    var list = provider.quotations.where((q) {
      final matchSearch = q.customerName.toLowerCase().contains(_search.toLowerCase()) ||
          q.number.toLowerCase().contains(_search.toLowerCase());
      final matchStatus = _filterStatus == null || q.status == _filterStatus;
      return matchSearch && matchStatus;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Penawaran'),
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
                    hintText: 'Cari penawaran...',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _StatusFilterChip(
                        label: 'Semua',
                        selected: _filterStatus == null,
                        onTap: () => setState(() => _filterStatus = null),
                      ),
                      ...QuotationStatus.values.map((s) => _StatusFilterChip(
                            label: s.label,
                            selected: _filterStatus == s,
                            onTap: () => setState(() => _filterStatus = s),
                            color: quotationStatusColor(s),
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
                    icon: Icons.request_quote_outlined,
                    title: 'Belum ada penawaran',
                    subtitle: 'Tap tombol + untuk membuat penawaran baru',
                    buttonLabel: 'Buat Penawaran',
                    onButton: () => _openForm(context),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: list.length,
                    itemBuilder: (ctx, i) => _QuotationCard(
                      quotation: list[i],
                      onEdit: () => _openForm(context, existing: list[i]),
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Penawaran Baru'),
      ),
    );
  }

  void _openForm(BuildContext context, {QuotationModel? existing}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuotationFormScreen(existing: existing),
      ),
    );
  }
}

class _StatusFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;
  const _StatusFilterChip(
      {required this.label,
      required this.selected,
      required this.onTap,
      this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.primary;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? c.withOpacity(0.12) : AppColors.background,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: selected ? c : AppColors.border),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? c : AppColors.textSecondary,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

// ---- Quotation Card ----
class _QuotationCard extends StatelessWidget {
  final QuotationModel quotation;
  final VoidCallback onEdit;
  const _QuotationCard({required this.quotation, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final q = quotation;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => QuotationDetailScreen(quotationId: q.id),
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
                  Text(q.number,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                              fontSize: 12)),
                  QuotationStatusBadge(status: q.status),
                ],
              ),
              const SizedBox(height: 8),
              Text(q.customerName,
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(formatDate(q.date),
                      style: Theme.of(context).textTheme.bodyMedium),
                  Text(
                    formatCurrency(q.total),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text('Berlaku s/d ${formatDate(q.validUntil)}',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}

// =================== QUOTATION DETAIL ===================
class QuotationDetailScreen extends StatelessWidget {
  final String quotationId;
  const QuotationDetailScreen({super.key, required this.quotationId});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final q = provider.quotations.firstWhere((x) => x.id == quotationId,
        orElse: () => throw Exception('Not found'));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(q.number),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_outlined),
            tooltip: 'Download PDF',
            onPressed: () => _exportPdf(context, q, provider),
          ),
          PopupMenuButton<String>(
            onSelected: (val) async {
              if (val == 'edit') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => QuotationFormScreen(existing: q)),
                );
              } else if (val == 'pdf') {
                _exportPdf(context, q, provider);
              } else if (val == 'convert') {
                _convertToInvoice(context, q, provider);
              } else if (val == 'delete') {
                _delete(context, q, provider);
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              const PopupMenuItem(value: 'pdf', child: Text('Export PDF')),
              if (q.status != QuotationStatus.accepted &&
                  q.convertedInvoiceId == null)
                const PopupMenuItem(
                    value: 'convert', child: Text('Konversi ke Invoice')),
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
            // Status row
            Row(
              children: [
                QuotationStatusBadge(status: q.status),
                const SizedBox(width: 8),
                if (q.convertedInvoiceId != null)
                  const StatusBadge(
                      label: 'Sudah Dikonversi',
                      color: AppColors.success),
              ],
            ),
            const SizedBox(height: 16),
            _InfoCard(children: [
              _InfoRow(label: 'No. Penawaran', value: q.number),
              _InfoRow(label: 'Pelanggan', value: q.customerName),
              _InfoRow(label: 'Tanggal', value: formatDate(q.date)),
              _InfoRow(
                  label: 'Berlaku Hingga', value: formatDate(q.validUntil)),
              if (q.notes.isNotEmpty) _InfoRow(label: 'Catatan', value: q.notes),
            ]),
            const SizedBox(height: 16),
            // Items
            Text('Daftar Item', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            _ItemsTable(
                items: q.items,
                subtotal: q.subtotal,
                tax: q.taxAmount,
                taxPercent: q.taxPercent,
                total: q.total),
            const SizedBox(height: 24),
            // Status change buttons
            if (q.status == QuotationStatus.draft) ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _changeStatus(
                          context, q, QuotationStatus.rejected, provider),
                      icon: const Icon(Icons.close, color: AppColors.error),
                      label: const Text('Tolak',
                          style: TextStyle(color: AppColors.error)),
                      style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.error)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _changeStatus(
                          context, q, QuotationStatus.sent, provider),
                      icon: const Icon(Icons.send),
                      label: const Text('Kirim'),
                    ),
                  ),
                ],
              ),
            ],
            if (q.status == QuotationStatus.sent &&
                q.convertedInvoiceId == null) ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _changeStatus(
                          context, q, QuotationStatus.rejected, provider),
                      style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.error),
                          foregroundColor: AppColors.error),
                      child: const Text('Ditolak'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () =>
                          _convertToInvoice(context, q, provider),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success),
                      child: const Text('Terima & Buat Invoice'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _exportPdf(
      BuildContext context, QuotationModel q, AppProvider provider) async {
    try {
      // Find customer details
      final customer = provider.customers.where((c) => c.id == q.customerId).firstOrNull;
      final file = await PdfService.generateQuotationPdf(q, provider.currentUser!, customer: customer);
      await PdfService.sharePdf(file);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _convertToInvoice(
      BuildContext context, QuotationModel q, AppProvider provider) async {
    DateTime dueDate = DateTime.now().add(const Duration(days: 14));
    await showDatePicker(
      context: context,
      initialDate: dueDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'Pilih Tanggal Jatuh Tempo',
    ).then((picked) {
      if (picked != null) dueDate = picked;
    });
    if (!context.mounted) return;
    await provider.convertToInvoice(q, dueDate);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Berhasil dikonversi ke invoice!')));
      Navigator.pop(context);
    }
  }

  Future<void> _changeStatus(BuildContext context, QuotationModel q,
      QuotationStatus status, AppProvider provider) async {
    q.status = status;
    await provider.updateQuotation(q);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Status diubah ke ${status.label}')));
    }
  }

  Future<void> _delete(
      BuildContext context, QuotationModel q, AppProvider provider) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus Penawaran'),
        content: Text('Hapus penawaran ${q.number}?'),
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
      await provider.deleteQuotation(q.id);
      if (context.mounted) Navigator.pop(context);
    }
  }
}

// =================== QUOTATION FORM ===================
class QuotationFormScreen extends StatefulWidget {
  final QuotationModel? existing;
  const QuotationFormScreen({super.key, this.existing});

  @override
  State<QuotationFormScreen> createState() => _QuotationFormScreenState();
}

class _QuotationFormScreenState extends State<QuotationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _uuid = const Uuid();

  CustomerModel? _selectedCustomer;
  DateTime _validUntil = DateTime.now().add(const Duration(days: 14));
  final _notesCtrl = TextEditingController();
  double _taxPercent = 11;
  List<LineItem> _items = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      final q = widget.existing!;
      _validUntil = q.validUntil;
      _notesCtrl.text = q.notes;
      _taxPercent = q.taxPercent;
      _items = List.from(q.items);
      // Load customer after build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final customers = context.read<AppProvider>().customers;
        final customer = customers.where((c) => c.id == q.customerId).firstOrNull;
        if (customer != null) setState(() => _selectedCustomer = customer);
      });
    } else {
      // Default values for new quotation
      _validUntil = DateTime.now().add(const Duration(days: 90)); // +3 months
      _notesCtrl.text = 'Produksi dimulai setelah PO diterima. Maksimal produksi 30 hari per 150 pcs';
      _taxPercent = 0; // 0% PPN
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
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCustomer == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Pilih pelanggan dulu')));
      return;
    }
    if (_items.isEmpty || _items.every((i) => i.description.isEmpty)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Tambah minimal 1 item')));
      return;
    }

    setState(() => _loading = true);
    final provider = context.read<AppProvider>();
    try {
      if (widget.existing != null) {
        final q = widget.existing!;
        q.customerId = _selectedCustomer!.id;
        q.customerName = _selectedCustomer!.name;
        q.items = _items;
        q.validUntil = _validUntil;
        q.notes = _notesCtrl.text;
        q.taxPercent = _taxPercent;
        await provider.updateQuotation(q);
        if (mounted) {
          Navigator.pop(context); // Pop form
          Navigator.pop(context); // Pop detail to refresh list
        }
      } else {
        final newQuotation = await provider.addQuotation(
          customerId: _selectedCustomer!.id,
          customerName: _selectedCustomer!.name,
          items: _items,
          validUntil: _validUntil,
          notes: _notesCtrl.text,
          taxPercent: _taxPercent,
        );
        if (mounted) {
          Navigator.pop(context); // Pop form
          // Navigate to detail page
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => QuotationDetailScreen(quotationId: newQuotation.id),
            ),
          );
        }
      }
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
        title: Text(widget.existing == null ? 'Buat Penawaran' : 'Edit Penawaran'),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Customer
              const FieldLabel(text: 'Pelanggan', required: true),
              _CustomerPicker(
                customers: provider.customers,
                selected: _selectedCustomer,
                onChanged: (c) => setState(() => _selectedCustomer = c),
              ),
              const SizedBox(height: 16),

              // Valid until
              const FieldLabel(text: 'Berlaku Hingga'),
              _DatePicker(
                date: _validUntil,
                onChanged: (d) => setState(() => _validUntil = d),
              ),
              const SizedBox(height: 16),

              // Tax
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

              // Items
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
              ..._items.asMap().entries.map((e) => _ItemRow(
                    index: e.key,
                    item: e.value,
                    onChanged: (item) =>
                        setState(() => _items[e.key] = item),
                    onDelete: () =>
                        setState(() => _items.removeAt(e.key)),
                  )),
              const SizedBox(height: 16),

              // Total
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _TotalRow('Subtotal', _subtotal),
                    _TotalRow('PPN ${_taxPercent.toStringAsFixed(0)}%', _tax),
                    const Divider(),
                    _TotalRow('Total', _total, bold: true),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Notes
              const FieldLabel(text: 'Catatan'),
              TextFormField(
                controller: _notesCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                    hintText: 'Syarat & ketentuan, catatan khusus...'),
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
                          ? 'Simpan Penawaran'
                          : 'Update Penawaran'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---- Shared form widgets ----
class _CustomerPicker extends StatelessWidget {
  final List<CustomerModel> customers;
  final CustomerModel? selected;
  final ValueChanged<CustomerModel?> onChanged;
  const _CustomerPicker(
      {required this.customers,
      required this.selected,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    if (customers.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.person_add_outlined, color: AppColors.textLight),
            const SizedBox(width: 8),
            Text('Belum ada pelanggan. Tambah dulu di profil.',
                style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      );
    }
    return DropdownButtonFormField<CustomerModel>(
      value: selected,
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.person_outlined),
        hintText: 'Pilih pelanggan',
      ),
      items: customers
          .map((c) => DropdownMenuItem(
                value: c,
                child: Text(c.name),
              ))
          .toList(),
      onChanged: onChanged,
    );
  }
}

class _DatePicker extends StatelessWidget {
  final DateTime date;
  final ValueChanged<DateTime> onChanged;
  const _DatePicker({required this.date, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime.now(),
          lastDate: DateTime.now().add(const Duration(days: 730)),
        );
        if (picked != null) onChanged(picked);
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
            Text(formatDate(date)),
            const Spacer(),
            const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _ItemRow extends StatefulWidget {
  final int index;
  final LineItem item;
  final ValueChanged<LineItem> onChanged;
  final VoidCallback onDelete;
  const _ItemRow(
      {required this.index,
      required this.item,
      required this.onChanged,
      required this.onDelete});

  @override
  State<_ItemRow> createState() => _ItemRowState();
}

class _ItemRowState extends State<_ItemRow> {
  late final TextEditingController _desc;
  late final TextEditingController _qty;
  late final TextEditingController _price;

  @override
  void initState() {
    super.initState();
    _desc = TextEditingController(text: widget.item.description);
    _qty = TextEditingController(text: widget.item.quantity.toString());
    _price = TextEditingController(
        text: widget.item.unitPrice.toInt().toString());
  }

  @override
  void dispose() {
    _desc.dispose();
    _qty.dispose();
    _price.dispose();
    super.dispose();
  }

  void _notify() {
    widget.onChanged(LineItem(
      description: _desc.text,
      quantity: int.tryParse(_qty.text) ?? 1,
      unitPrice: double.tryParse(_price.text) ?? 0,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text('Item ${widget.index + 1}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary)),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 18),
                onPressed: widget.onDelete,
                padding: EdgeInsets.zero,
              ),
            ],
          ),
          TextFormField(
            controller: _desc,
            decoration: const InputDecoration(
                labelText: 'Deskripsi', hintText: 'Nama produk / jasa'),
            onChanged: (_) => _notify(),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _qty,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'Qty'),
                  onChanged: (_) => _notify(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 4,
                child: TextField(
                  controller: _price,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                      labelText: 'Harga', prefixText: 'Rp '),
                  onChanged: (_) => _notify(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Subtotal: ${formatCurrency((int.tryParse(_qty.text) ?? 1) * (double.tryParse(_price.text) ?? 0))}',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final double amount;
  final bool bold;
  const _TotalRow(this.label, this.amount, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                    color: bold ? AppColors.primary : null,
                  )),
          Text(formatCurrency(amount),
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                    color: bold ? AppColors.primary : null,
                  )),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;
  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: children),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: Theme.of(context).textTheme.bodyMedium),
          ),
          const Text(': '),
          Expanded(
            child: Text(value,
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}

class _ItemsTable extends StatelessWidget {
  final List<LineItem> items;
  final double subtotal;
  final double tax;
  final double taxPercent;
  final double total;
  const _ItemsTable(
      {required this.items,
      required this.subtotal,
      required this.tax,
      required this.taxPercent,
      required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.vertical(top: Radius.circular(11)),
            ),
            child: Row(
              children: [
                const Expanded(
                    flex: 4,
                    child: Text('Deskripsi',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12))),
                const SizedBox(
                    width: 40,
                    child: Text('Qty',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12))),
                const SizedBox(width: 8),
                const Expanded(
                    flex: 2,
                    child: Text('Total',
                        textAlign: TextAlign.right,
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12))),
              ],
            ),
          ),
          ...items.map((item) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: AppColors.divider))),
                child: Row(
                  children: [
                    Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.description,
                                style: Theme.of(context).textTheme.bodyLarge),
                            Text(formatCurrency(item.unitPrice),
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11)),
                          ],
                        )),
                    SizedBox(
                        width: 40,
                        child: Text(item.quantity.toString(),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyLarge)),
                    const SizedBox(width: 8),
                    Expanded(
                        flex: 2,
                        child: Text(formatCurrency(item.subtotal),
                            textAlign: TextAlign.right,
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(fontWeight: FontWeight.w600))),
                  ],
                ),
              )),
          // Totals
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _TotalRow('Subtotal', subtotal),
                _TotalRow('PPN ${taxPercent.toStringAsFixed(0)}%', tax),
                const Divider(),
                _TotalRow('Total', total, bold: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

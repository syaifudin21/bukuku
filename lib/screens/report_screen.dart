// lib/screens/report_screen.dart

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/app_provider.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month;

  final _months = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
  ];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Laporan'),
        bottom: TabBar(
          controller: _tab,
          tabs: const [
            Tab(text: 'Bulanan'),
            Tab(text: 'Tahunan'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _MonthlyReport(
            provider: provider,
            year: _selectedYear,
            month: _selectedMonth,
            months: _months,
            onYearChanged: (y) => setState(() => _selectedYear = y),
            onMonthChanged: (m) => setState(() => _selectedMonth = m),
          ),
          _YearlyReport(
            provider: provider,
            year: _selectedYear,
            months: _months,
            onYearChanged: (y) => setState(() => _selectedYear = y),
          ),
        ],
      ),
    );
  }
}

// =================== MONTHLY REPORT ===================
class _MonthlyReport extends StatelessWidget {
  final AppProvider provider;
  final int year;
  final int month;
  final List<String> months;
  final ValueChanged<int> onYearChanged;
  final ValueChanged<int> onMonthChanged;

  const _MonthlyReport({
    required this.provider,
    required this.year,
    required this.month,
    required this.months,
    required this.onYearChanged,
    required this.onMonthChanged,
  });

  @override
  Widget build(BuildContext context) {
    final stats = provider.getMonthlyStats(year, month);
    final invoices = stats['invoices'] as List<InvoiceModel>;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Period Selector
          Row(
            children: [
              // Year
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: year,
                  decoration: const InputDecoration(labelText: 'Tahun'),
                  items: List.generate(5, (i) => DateTime.now().year - i)
                      .map((y) =>
                          DropdownMenuItem(value: y, child: Text('$y')))
                      .toList(),
                  onChanged: (v) => onYearChanged(v ?? year),
                ),
              ),
              const SizedBox(width: 12),
              // Month
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: month,
                  decoration: const InputDecoration(labelText: 'Bulan'),
                  items: List.generate(
                      12,
                      (i) => DropdownMenuItem(
                          value: i + 1, child: Text(months[i]))).toList(),
                  onChanged: (v) => onMonthChanged(v ?? month),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Summary Header Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.primaryLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${months[month - 1]} $year',
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                Text(
                  formatCurrency(stats['totalRevenue'] as double),
                  style: const TextStyle(
                      color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700),
                ),
                const Text('Total Invoice', style: TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Stats Grid
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.4,
            children: [
              StatCard(
                title: 'Terkumpul',
                value: formatCurrency(stats['totalCollected'] as double),
                icon: Icons.payments_outlined,
                color: AppColors.success,
              ),
              StatCard(
                title: 'Belum Lunas',
                value: formatCurrency(stats['totalUnpaid'] as double),
                icon: Icons.pending_actions_outlined,
                color: AppColors.warning,
              ),
              StatCard(
                title: 'Lunas',
                value: '${stats['paidCount']} invoice',
                icon: Icons.check_circle_outline,
                color: AppColors.success,
              ),
              StatCard(
                title: 'Jatuh Tempo',
                value: '${stats['overdueCount']} invoice',
                icon: Icons.warning_amber_outlined,
                color: (stats['overdueCount'] as int) > 0
                    ? AppColors.error
                    : AppColors.textLight,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Invoice List
          SectionHeader(
            title: 'Daftar Invoice (${invoices.length})',
          ),
          const SizedBox(height: 12),

          if (invoices.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text('Tidak ada invoice bulan ini',
                    style: TextStyle(color: AppColors.textSecondary)),
              ),
            )
          else
            ...invoices.map((inv) => _InvoiceRow(invoice: inv)),

          // Payment breakdown
          if (invoices.isNotEmpty) ...[
            const SizedBox(height: 24),
            _PaymentBreakdown(invoices: invoices),
          ],
        ],
      ),
    );
  }
}

class _InvoiceRow extends StatelessWidget {
  final InvoiceModel invoice;
  const _InvoiceRow({required this.invoice});

  @override
  Widget build(BuildContext context) {
    final inv = invoice;
    final status = inv.computedStatus;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(inv.customerName,
                    style: Theme.of(context)
                        .textTheme
                        .bodyLarge
                        ?.copyWith(fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text(inv.number,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(fontSize: 12)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(formatCurrency(inv.total),
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(fontWeight: FontWeight.w700, fontSize: 13)),
              const SizedBox(height: 4),
              InvoiceStatusBadge(status: status),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentBreakdown extends StatelessWidget {
  final List<InvoiceModel> invoices;
  const _PaymentBreakdown({required this.invoices});

  @override
  Widget build(BuildContext context) {
    // Group payments by method
    final methods = <String, double>{};
    for (final inv in invoices) {
      for (final p in inv.payments) {
        methods[p.method] = (methods[p.method] ?? 0) + p.amount;
      }
    }

    if (methods.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Metode Pembayaran', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: methods.entries.map((e) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(e.key, style: Theme.of(context).textTheme.bodyLarge),
                  Text(formatCurrency(e.value),
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.success)),
                ],
              ),
            )).toList(),
          ),
        ),
      ],
    );
  }
}

// =================== YEARLY REPORT ===================
class _YearlyReport extends StatelessWidget {
  final AppProvider provider;
  final int year;
  final List<String> months;
  final ValueChanged<int> onYearChanged;

  const _YearlyReport({
    required this.provider,
    required this.year,
    required this.months,
    required this.onYearChanged,
  });

  @override
  Widget build(BuildContext context) {
    final data = provider.getYearlyMonthlyData(year);
    final totalRevenue = data.fold(0.0, (s, m) => s + (m['revenue'] as double));
    final totalCollected = data.fold(0.0, (s, m) => s + (m['collected'] as double));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Year Selector
          DropdownButtonFormField<int>(
            value: year,
            decoration: const InputDecoration(labelText: 'Tahun'),
            items: List.generate(5, (i) => DateTime.now().year - i)
                .map((y) => DropdownMenuItem(value: y, child: Text('$y')))
                .toList(),
            onChanged: (v) => onYearChanged(v ?? year),
          ),
          const SizedBox(height: 20),

          // Year Summary
          Row(
            children: [
              Expanded(
                child: StatCard(
                  title: 'Total Invoice $year',
                  value: formatCurrency(totalRevenue),
                  icon: Icons.receipt_long,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  title: 'Terkumpul $year',
                  value: formatCurrency(totalCollected),
                  icon: Icons.payments_outlined,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Bar Chart
          Text('Grafik Pendapatan', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          Container(
            height: 220,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: data.fold(0.0, (m, d) => d['revenue'] > m ? d['revenue'] : m) * 1.2 + 1,
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        const labels = ['J','F','M','A','M','J','J','A','S','O','N','D'];
                        return Text(
                          labels[value.toInt()],
                          style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: data.asMap().entries.map((e) => BarChartGroupData(
                  x: e.key,
                  barRods: [
                    BarChartRodData(
                      toY: (e.value['revenue'] as double),
                      color: AppColors.primary.withOpacity(0.7),
                      width: 14,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                    ),
                    BarChartRodData(
                      toY: (e.value['collected'] as double),
                      color: AppColors.success.withOpacity(0.7),
                      width: 14,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                    ),
                  ],
                )).toList(),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Legend(color: AppColors.primary.withOpacity(0.7), label: 'Invoice'),
              const SizedBox(width: 20),
              _Legend(color: AppColors.success.withOpacity(0.7), label: 'Terkumpul'),
            ],
          ),
          const SizedBox(height: 24),

          // Monthly breakdown table
          Text('Rekap per Bulan', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(11)),
                  ),
                  child: const Row(
                    children: [
                      Expanded(flex: 2, child: Text('Bulan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12))),
                      Expanded(flex: 3, child: Text('Invoice', textAlign: TextAlign.right, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12))),
                      Expanded(flex: 3, child: Text('Terkumpul', textAlign: TextAlign.right, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12))),
                    ],
                  ),
                ),
                ...data.asMap().entries.map((e) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: e.key % 2 == 0 ? AppColors.surface : AppColors.background,
                    border: const Border(bottom: BorderSide(color: AppColors.divider)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(months[e.key].substring(0, 3),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          formatCurrency(e.value['revenue'] as double),
                          textAlign: TextAlign.right,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 12),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          formatCurrency(e.value['collected'] as double),
                          textAlign: TextAlign.right,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontSize: 12,
                            color: AppColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12)),
      ],
    );
  }
}

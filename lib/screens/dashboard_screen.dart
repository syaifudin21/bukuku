// lib/screens/dashboard_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/app_provider.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final now = DateTime.now();
    final stats = provider.getMonthlyStats(now.year, now.month);
    final invoices = provider.invoices;

    // Count by status
    int overdueCount = invoices.where((i) => i.computedStatus == InvoiceStatus.overdue).length;
    int unpaidCount = invoices.where((i) => i.computedStatus == InvoiceStatus.unpaid).length;

    // Recent invoices (last 5)
    final recent = invoices.take(5).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => provider.loadData(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(bottom: BorderSide(color: AppColors.border)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Selamat Datang 👋',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          Text(
                            provider.currentUser?.name ?? '',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ],
                      ),
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            (provider.currentUser?.name ?? 'U')[0].toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Month Summary Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.primary,
                              AppColors.primaryLight,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              monthFormatter.format(now),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              formatCurrency(stats['totalRevenue'] as double),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Text(
                              'Total Invoice Bulan Ini',
                              style: TextStyle(color: Colors.white70, fontSize: 13),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                _miniStat(context, 'Terkumpul',
                                    formatCurrency(stats['totalCollected'] as double),
                                    Colors.white),
                                const SizedBox(width: 24),
                                _miniStat(context, 'Belum Lunas',
                                    formatCurrency(stats['totalUnpaid'] as double),
                                    Colors.white70),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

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
                            title: 'Invoice Bulan Ini',
                            value: '${stats['invoiceCount']}',
                            subtitle: '${stats['paidCount']} lunas',
                            icon: Icons.receipt_long,
                            color: AppColors.primary,
                          ),
                          StatCard(
                            title: 'Jatuh Tempo',
                            value: '$overdueCount',
                            subtitle: 'segera bayar',
                            icon: Icons.warning_rounded,
                            color: overdueCount > 0 ? AppColors.error : AppColors.success,
                          ),
                          StatCard(
                            title: 'Belum Dibayar',
                            value: '$unpaidCount',
                            subtitle: 'menunggu',
                            icon: Icons.pending_outlined,
                            color: AppColors.warning,
                          ),
                          StatCard(
                            title: 'Pelanggan',
                            value: '${provider.customers.length}',
                            subtitle: 'total pelanggan',
                            icon: Icons.people_outline,
                            color: AppColors.info,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Recent Invoices
                      SectionHeader(
                        title: 'Invoice Terbaru',
                        trailing: TextButton(
                          onPressed: () {},
                          child: const Text('Lihat Semua'),
                        ),
                      ),
                      const SizedBox(height: 12),

                      if (recent.isEmpty)
                        EmptyState(
                          icon: Icons.receipt_long_outlined,
                          title: 'Belum ada invoice',
                          subtitle: 'Buat invoice pertama Anda',
                        )
                      else
                        ...recent.map((inv) => _InvoiceListTile(inv: inv)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _miniStat(BuildContext context, String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: color, fontSize: 11)),
        Text(value,
            style: TextStyle(
                color: color, fontSize: 13, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _InvoiceListTile extends StatelessWidget {
  final InvoiceModel inv;
  const _InvoiceListTile({required this.inv});

  @override
  Widget build(BuildContext context) {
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
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.receipt_long,
                color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 12),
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
                Text('${inv.number} · ${formatDate(inv.date)}',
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
              Text(
                formatCurrency(inv.total),
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const SizedBox(height: 4),
              InvoiceStatusBadge(status: status),
            ],
          ),
        ],
      ),
    );
  }
}

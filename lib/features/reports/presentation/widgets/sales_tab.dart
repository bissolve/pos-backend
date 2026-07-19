import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme.dart';
import '../../providers/reports_provider.dart';
import 'report_widgets.dart';

class SalesTab extends ConsumerWidget {
  const SalesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(salesSummaryProvider);
    final aed = NumberFormat.currency(symbol: 'AED ', decimalDigits: 2);

    return summaryAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (summary) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                KpiCard(
                  label: 'Orders',
                  value: '${summary.orders.length}',
                  icon: Icons.receipt_long,
                  color: AppTheme.primary,
                ),
                const SizedBox(width: 16),
                KpiCard(
                  label: 'Revenue',
                  value: aed.format(summary.totalRevenue),
                  icon: Icons.payments_outlined,
                  color: AppTheme.secondary,
                ),
                const SizedBox(width: 16),
                KpiCard(
                  label: 'Paid Orders',
                  value: '${summary.paidOrders.length}',
                  icon: Icons.check_circle_outline,
                  color: AppTheme.secondary,
                ),
              ],
            ),
            const SizedBox(height: 28),
            const Text('Orders by Channel',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            ReportBarChart(data: summary.byChannel),
            const SizedBox(height: 28),
            const Text('Orders by Status',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            ReportBarChart(
              data: summary.byStatus,
              colorMap: {
                'pending': AppTheme.warning,
                'confirmed': AppTheme.primary,
                'preparing': const Color(0xFFFF8C00),
                'ready': AppTheme.secondary,
                'completed': Colors.white38,
                'cancelled': AppTheme.danger,
              },
            ),
            const SizedBox(height: 28),
            const Text('Paid Orders',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            if (summary.paidOrders.isEmpty)
              const Text('No paid orders in this range',
                  style: TextStyle(color: Colors.white38))
            else
              ...summary.paidOrders.take(30).map((o) => _OrderRow(order: o)),
          ],
        ),
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  final Order order;
  const _OrderRow({required this.order});

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd MMM • HH:mm');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Text(order.orderNumber,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: AppTheme.primary)),
            const SizedBox(width: 16),
            Text(order.channel.replaceAll('_', ' '),
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
            const Spacer(),
            Text(fmt.format(order.createdAt),
                style: const TextStyle(color: Colors.white38, fontSize: 12)),
            const SizedBox(width: 16),
            Text(
              order.paymentMethod?.toUpperCase() ?? 'PAID',
              style: const TextStyle(
                  color: AppTheme.secondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

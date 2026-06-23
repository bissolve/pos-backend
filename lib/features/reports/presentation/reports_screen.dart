import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../main.dart';
import '../../ordering/providers/ordering_provider.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(todayStatsProvider);
    final ordersAsync = ref.watch(allOrdersProvider);
    final aed = NumberFormat.currency(symbol: 'AED ', decimalDigits: 2);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Reports & Analytics')),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (orders) {
          // Compute stats
          final completed =
              orders.where((o) => o.isPaid).toList();
          final byChannel = <String, int>{};
          for (final o in orders) {
            byChannel[o.channel] = (byChannel[o.channel] ?? 0) + 1;
          }
          final byStatus = <String, int>{};
          for (final o in orders) {
            byStatus[o.status] = (byStatus[o.status] ?? 0) + 1;
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Today's KPI cards
                statsAsync.when(
                  loading: () => const SizedBox(height: 80),
                  error: (_, __) => const SizedBox(),
                  data: (stats) => Row(
                    children: [
                      _KpiCard(
                        label: "Today's Orders",
                        value: '${stats.$1}',
                        icon: Icons.receipt_long,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 16),
                      _KpiCard(
                        label: "Today's Revenue",
                        value: aed.format(stats.$2),
                        icon: Icons.payments_outlined,
                        color: AppTheme.secondary,
                      ),
                      const SizedBox(width: 16),
                      _KpiCard(
                        label: 'Total Orders',
                        value: '${orders.length}',
                        icon: Icons.bar_chart,
                        color: AppTheme.warning,
                      ),
                      const SizedBox(width: 16),
                      _KpiCard(
                        label: 'Paid Orders',
                        value: '${completed.length}',
                        icon: Icons.check_circle_outline,
                        color: AppTheme.secondary,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),
                const Text('Orders by Channel',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                _BarChart(data: byChannel),

                const SizedBox(height: 28),
                const Text('Orders by Status',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                _BarChart(
                  data: byStatus,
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
                const Text('Recent Paid Orders',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                ...completed
                    .take(10)
                    .map((o) => _RecentOrderRow(order: o, db: ref.read(dbProvider))),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _KpiCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: color.withValues(alpha: 0.25), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(width: 8),
                Text(label,
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarChart extends StatelessWidget {
  final Map<String, int> data;
  final Map<String, Color>? colorMap;
  const _BarChart({required this.data, this.colorMap});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Text('No data yet',
          style: TextStyle(color: Colors.white38));
    }
    final max = data.values.reduce((a, b) => a > b ? a : b);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: data.entries.map((e) {
          final pct = max == 0 ? 0.0 : e.value / max;
          final color = colorMap?[e.key] ?? AppTheme.primary;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 100,
                  child: Text(
                    e.key.replaceAll('_', ' ').toUpperCase(),
                    style: const TextStyle(
                        fontSize: 11,
                        color: Colors.white54,
                        fontWeight: FontWeight.w600),
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      Container(
                        height: 24,
                        decoration: BoxDecoration(
                          color:
                              Colors.white.withValues(alpha: 0.04),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      FractionallySizedBox(
                        widthFactor: pct.toDouble(),
                        child: Container(
                          height: 24,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                                color: color.withValues(alpha: 0.5),
                                width: 1),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text('${e.value}',
                    style: TextStyle(
                        color: color, fontWeight: FontWeight.w700)),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _RecentOrderRow extends StatelessWidget {
  final Order order;
  final AppDatabase db;
  const _RecentOrderRow({required this.order, required this.db});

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
                style: const TextStyle(
                    color: Colors.white54, fontSize: 12)),
            const Spacer(),
            Text(fmt.format(order.createdAt),
                style: const TextStyle(
                    color: Colors.white38, fontSize: 12)),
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

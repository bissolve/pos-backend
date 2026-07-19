import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../providers/reports_provider.dart';

/// Shared list view for both "Waiter Performance" and "Delivery Performance"
/// tabs — same shape, keyed on a different staff role/provider.
class StaffPerformanceTab extends ConsumerWidget {
  final FutureProvider<List<StaffPerformanceRow>> provider;
  final String emptyMessage;
  final IconData icon;

  const StaffPerformanceTab({
    super.key,
    required this.provider,
    required this.emptyMessage,
    required this.icon,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rowsAsync = ref.watch(provider);
    final aed = NumberFormat.currency(symbol: 'AED ', decimalDigits: 2);

    return rowsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (rows) {
        if (rows.isEmpty) {
          return Center(
            child: Text(emptyMessage,
                style: const TextStyle(color: Colors.white38)),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: rows.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (ctx, i) {
            final row = rows[i];
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(top: 8),
                leading: Icon(icon, color: AppTheme.primary),
                title: Text(row.name,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${row.orderCount} orders',
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 12)),
                trailing: Text(
                  aed.format(row.totalRevenue),
                  style: const TextStyle(
                      color: AppTheme.secondary,
                      fontWeight: FontWeight.w800,
                      fontSize: 15),
                ),
                children: row.orders.map((o) {
                  final fmt = DateFormat('dd MMM • HH:mm');
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 4, vertical: 4),
                    child: Row(
                      children: [
                        Text(o.orderNumber,
                            style: const TextStyle(
                                fontSize: 12, color: AppTheme.primary)),
                        const SizedBox(width: 12),
                        Text(o.status,
                            style: const TextStyle(
                                fontSize: 12, color: Colors.white54)),
                        const Spacer(),
                        Text(fmt.format(o.createdAt),
                            style: const TextStyle(
                                fontSize: 11, color: Colors.white38)),
                      ],
                    ),
                  );
                }).toList(),
              ),
            );
          },
        );
      },
    );
  }
}

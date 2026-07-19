import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../main.dart';
import '../../providers/reports_provider.dart';
import 'report_widgets.dart';

class InventoryWasteTab extends ConsumerWidget {
  const InventoryWasteTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wasteAsync = ref.watch(wasteTransactionsProvider);
    final inventoryAsync = ref.watch(inventoryItemsForWasteProvider);
    final aed = NumberFormat.currency(symbol: 'AED ', decimalDigits: 2);
    final fmt = DateFormat('dd MMM • HH:mm');

    return wasteAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (transactions) {
        return inventoryAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('$e')),
          data: (items) {
            final byId = {for (final i in items) i.id: i};

            final byItem = <int, List<InventoryTransaction>>{};
            for (final t in transactions) {
              byItem.putIfAbsent(t.itemId, () => []).add(t);
            }

            double totalCost = 0;
            for (final t in transactions) {
              final item = byId[t.itemId];
              if (item != null) totalCost += t.quantity * item.unitCost;
            }

            final byItemCount = <String, int>{
              for (final entry in byItem.entries)
                (byId[entry.key]?.name ?? 'Unknown'): entry.value.length,
            };

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      KpiCard(
                        label: 'Waste Entries',
                        value: '${transactions.length}',
                        icon: Icons.report_problem_outlined,
                        color: Colors.orange,
                      ),
                      const SizedBox(width: 16),
                      KpiCard(
                        label: 'Estimated Cost',
                        value: aed.format(totalCost),
                        icon: Icons.money_off,
                        color: AppTheme.danger,
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  const Text('Waste by Item',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  ReportBarChart(data: byItemCount),
                  const SizedBox(height: 28),
                  const Text('Waste Log',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  if (transactions.isEmpty)
                    const Text('No waste logged in this range',
                        style: TextStyle(color: Colors.white38))
                  else
                    ...transactions.map((t) {
                      final item = byId[t.itemId];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(item?.name ?? 'Unknown item',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13)),
                                    if (t.notes != null)
                                      Text(t.notes!,
                                          style: const TextStyle(
                                              color: Colors.white38,
                                              fontSize: 11)),
                                  ],
                                ),
                              ),
                              Text(
                                '-${t.quantity} ${item?.unit ?? ''}',
                                style: const TextStyle(
                                    color: AppTheme.danger,
                                    fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(width: 16),
                              Text(fmt.format(t.createdAt),
                                  style: const TextStyle(
                                      color: Colors.white38, fontSize: 12)),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

final inventoryItemsForWasteProvider =
    FutureProvider<List<InventoryItem>>((ref) async {
  final db = ref.watch(dbProvider);
  return db.inventoryDao.watchInventory().first;
});

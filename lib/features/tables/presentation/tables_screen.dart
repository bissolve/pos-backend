import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/drift.dart' show Value;
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../main.dart';
import '../providers/tables_provider.dart';

class TablesScreen extends ConsumerWidget {
  const TablesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tablesAsync = ref.watch(tablesStreamProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Floor Plan'),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.delivery_dining, size: 18),
            label: const Text('New Delivery Order'),
            onPressed: () => context.push('/order/delivery'),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Table'),
            onPressed: () => _showAddTableDialog(context, ref),
          ),
          const SizedBox(width: 8),
          _LegendChip(color: AppTheme.tableAvailable, label: 'Available'),
          _LegendChip(color: AppTheme.tableOccupied, label: 'Occupied'),
          _LegendChip(color: AppTheme.tableReserved, label: 'Reserved'),
          _LegendChip(color: AppTheme.tableCleaning, label: 'Cleaning'),
          const SizedBox(width: 12),
        ],
      ),
      body: tablesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (tables) {
          if (tables.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.table_bar, size: 64, color: Colors.white24),
                  SizedBox(height: 16),
                  Text('No tables yet', style: TextStyle(color: Colors.white38)),
                ],
              ),
            );
          }

          // Group by zone
          final zones = <String, List<RestaurantTable>>{};
          for (final t in tables) {
            zones.putIfAbsent(t.zone, () => []).add(t);
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: zones.entries.map((entry) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12, top: 8),
                      child: Text(
                        entry.key.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                    Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      children: entry.value
                          .map((t) => _TableCard(table: t))
                          .toList(),
                    ),
                    const SizedBox(height: 28),
                  ],
                );
              }).toList(),
            ),
          );
        },
      ),
    );
  }

  void _showAddTableDialog(BuildContext context, WidgetRef ref) {
    final numCtrl = TextEditingController();
    final capCtrl = TextEditingController(text: '4');
    String zone = 'Main Hall';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Add New Table'),
        content: StatefulBuilder(
          builder: (ctx, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: numCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Table Number'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: capCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Capacity'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: zone,
                dropdownColor: AppTheme.surfaceVariant,
                decoration: const InputDecoration(labelText: 'Zone'),
                items: ['Main Hall', 'Terrace', 'VIP', 'Private Dining']
                    .map((z) =>
                        DropdownMenuItem(value: z, child: Text(z)))
                    .toList(),
                onChanged: (v) => setState(() => zone = v!),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final num = int.tryParse(numCtrl.text);
              final cap = int.tryParse(capCtrl.text) ?? 4;
              if (num == null) return;
              await ref.read(dbProvider).tablesDao.insertTable(
                    RestaurantTablesCompanion.insert(
                      tableNumber: num,
                      zone: Value(zone),
                      capacity: Value(cap),
                    ),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Add Table'),
          ),
        ],
      ),
    );
  }
}

class _TableCard extends ConsumerWidget {
  final RestaurantTable table;
  const _TableCard({required this.table});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = AppTheme.tableStatusColor(table.status);
    final isOccupied = table.status == 'occupied';

    return GestureDetector(
      onTap: () {
        if (table.status == 'available') {
          context.push('/order/${table.id}?num=${table.tableNumber}');
        } else if (isOccupied && table.currentOrderId != null) {
          context.push('/order/${table.id}?num=${table.tableNumber}');
        } else {
          _showStatusMenu(context, ref);
        }
      },
      onLongPress: () => _showManagementSheet(context, ref),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 130,
        height: 130,
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: statusColor.withValues(alpha: isOccupied ? 0.8 : 0.4),
            width: isOccupied ? 2.5 : 1.5,
          ),
          boxShadow: isOccupied
              ? [
                  BoxShadow(
                    color: statusColor.withValues(alpha: 0.15),
                    blurRadius: 12,
                    spreadRadius: 2,
                  )
                ]
              : null,
        ),
        child: Stack(
          children: [
            // Status indicator dot
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${table.tableNumber}',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      color: isOccupied ? statusColor : Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${table.capacity} seats',
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 11),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      AppTheme.tableStatusLabel(table.status),
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (isOccupied)
              Positioned(
                bottom: 8,
                left: 0,
                right: 0,
                child: Center(
                  child: Text(
                    'TAP TO VIEW ORDER',
                    style: TextStyle(
                      fontSize: 8,
                      color: Colors.white38,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showStatusMenu(BuildContext context, WidgetRef ref) =>
      _showManagementSheet(context, ref);

  void _showManagementSheet(BuildContext context, WidgetRef ref) {
    final db = ref.read(dbProvider);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Table ${table.tableNumber}',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(width: 10),
                Text('${table.zone} • ${table.capacity} seats',
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 13)),
              ],
            ),
            const SizedBox(height: 6),
            const Divider(),
            // Edit
            ListTile(
              leading: const Icon(Icons.edit_outlined,
                  color: AppTheme.primary),
              title: const Text('Edit Table'),
              onTap: () {
                Navigator.pop(ctx);
                _showEditDialog(context, ref);
              },
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            // Status options
            ...[
              ('available', Icons.check_circle_outline, 'Mark Available'),
              ('reserved', Icons.event_available, 'Mark Reserved'),
              ('cleaning', Icons.cleaning_services, 'Mark Cleaning'),
            ].map((item) => ListTile(
                  leading: Icon(item.$2,
                      color: AppTheme.tableStatusColor(item.$1)),
                  title: Text(item.$3),
                  selected: table.status == item.$1,
                  selectedColor: AppTheme.tableStatusColor(item.$1),
                  onTap: () async {
                    await db.tablesDao.setTableStatus(table.id, item.$1);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                )),
            const Divider(height: 1, indent: 16, endIndent: 16),
            // Delete
            ListTile(
              leading:
                  const Icon(Icons.delete_outline, color: AppTheme.danger),
              title: const Text('Delete Table',
                  style: TextStyle(color: AppTheme.danger)),
              onTap: () async {
                Navigator.pop(ctx);
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (d) => AlertDialog(
                    backgroundColor: AppTheme.surface,
                    title: Text(
                        'Delete Table ${table.tableNumber}?'),
                    content: const Text(
                        'This cannot be undone. Any current order will be unlinked.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(d, false),
                          child: const Text('Cancel')),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.danger),
                        onPressed: () => Navigator.pop(d, true),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await db.tablesDao.deleteTable(table.id);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showEditDialog(BuildContext context, WidgetRef ref) {
    final numCtrl =
        TextEditingController(text: '${table.tableNumber}');
    final capCtrl =
        TextEditingController(text: '${table.capacity}');
    String zone = table.zone;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text('Edit Table ${table.tableNumber}'),
        content: StatefulBuilder(
          builder: (ctx, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: numCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Table Number'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: capCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Capacity'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: zone,
                dropdownColor: AppTheme.surfaceVariant,
                decoration: const InputDecoration(labelText: 'Zone'),
                items: ['Main Hall', 'Terrace', 'VIP', 'Private Dining']
                    .map((z) => DropdownMenuItem(
                        value: z, child: Text(z)))
                    .toList(),
                onChanged: (v) => setState(() => zone = v!),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final num = int.tryParse(numCtrl.text);
              final cap = int.tryParse(capCtrl.text) ?? table.capacity;
              if (num == null) return;
              await ref.read(dbProvider).tablesDao.updateTable(
                    RestaurantTablesCompanion(
                      id: Value(table.id),
                      tableNumber: Value(num),
                      capacity: Value(cap),
                      zone: Value(zone),
                    ),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _LegendChip extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendChip({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 8,
              height: 8,
              decoration:
                  BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(label,
              style: const TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }
}

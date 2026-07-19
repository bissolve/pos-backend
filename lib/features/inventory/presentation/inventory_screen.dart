import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../main.dart';
import '../../bill_scan/presentation/bill_scan_screen.dart';
import '../../bill_scan/services/bill_scan_api_service.dart';
import '../providers/inventory_provider.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  String _search = '';
  String? _filterCategory;

  @override
  Widget build(BuildContext context) {
    final inventoryAsync = ref.watch(inventoryStreamProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Inventory'),
        actions: [
          SizedBox(
            width: 220,
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search items…',
                prefixIcon: Icon(Icons.search, size: 18),
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 10),
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          const SizedBox(width: 12),
          TextButton.icon(
            icon: const Icon(Icons.document_scanner_outlined, size: 18),
            label: const Text('Scan Bill'),
            onPressed: () => _scanBill(context),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Item'),
            onPressed: () => _showAddItem(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: inventoryAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (items) {
          var filtered = items
              .where((i) =>
                  i.name.toLowerCase().contains(_search.toLowerCase()))
              .toList();
          if (_filterCategory != null) {
            filtered = filtered
                .where((i) => i.category == _filterCategory)
                .toList();
          }

          final lowStock =
              filtered.where((i) => i.currentStock <= i.lowStockThreshold);

          // All unique categories
          final categories = items.map((i) => i.category).toSet().toList()
            ..sort();

          return Column(
            children: [
              // Low stock alert bar
              if (lowStock.isNotEmpty)
                Container(
                  color: AppTheme.danger.withValues(alpha: 0.1),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded,
                          color: AppTheme.danger, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        '${lowStock.length} items low on stock',
                        style: const TextStyle(
                            color: AppTheme.danger,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),

              // Category filter chips
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  children: [
                    FilterChip(
                      label: const Text('All'),
                      selected: _filterCategory == null,
                      onSelected: (_) =>
                          setState(() => _filterCategory = null),
                    ),
                    const SizedBox(width: 6),
                    ...categories.map((c) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            label: Text(c),
                            selected: _filterCategory == c,
                            onSelected: (_) =>
                                setState(() => _filterCategory = c),
                          ),
                        )),
                  ],
                ),
              ),

              // Table header
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 8),
                child: Row(
                  children: const [
                    Expanded(
                        flex: 3,
                        child: Text('Item',
                            style: TextStyle(
                                color: Colors.white38,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1))),
                    Expanded(
                        child: Text('Category',
                            style: TextStyle(
                                color: Colors.white38,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1))),
                    Expanded(
                        child: Text('Stock',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: Colors.white38,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1))),
                    Expanded(
                        child: Text('Unit Cost',
                            textAlign: TextAlign.end,
                            style: TextStyle(
                                color: Colors.white38,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1))),
                    SizedBox(width: 90),
                  ],
                ),
              ),
              const Divider(height: 1),

              // Item rows
              Expanded(
                child: ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, indent: 20, endIndent: 20),
                  itemBuilder: (ctx, i) =>
                      _InventoryRow(item: filtered[i]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _scanBill(BuildContext context) async {
    if (!await isBillScanAvailable()) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Bill scanning needs a backend connection — connect one from the sync screen first.'),
          backgroundColor: AppTheme.warning,
        ));
      }
      return;
    }
    if (context.mounted) {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => const BillScanScreen(),
      ));
    }
  }

  void _showAddItem(BuildContext context) {
    final nameCtrl = TextEditingController();
    final unitCtrl = TextEditingController(text: 'pcs');
    final stockCtrl = TextEditingController(text: '0');
    final thresholdCtrl = TextEditingController(text: '5');
    final costCtrl = TextEditingController(text: '0');
    final catCtrl = TextEditingController(text: 'General');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('New Inventory Item'),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Item Name')),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextField(
                      controller: unitCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Unit (kg/L/pcs)')),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                      controller: catCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Category')),
                ),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextField(
                      controller: stockCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Initial Stock')),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                      controller: thresholdCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Low Stock Alert')),
                ),
              ]),
              const SizedBox(height: 10),
              TextField(
                  controller: costCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Unit Cost (AED)')),
            ]),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.isEmpty) return;
              final db = ref.read(dbProvider);
              final id = await db.inventoryDao.insertItem(
                InventoryItemsCompanion.insert(
                  name: nameCtrl.text,
                  unit: Value(unitCtrl.text),
                  lowStockThreshold:
                      Value(double.tryParse(thresholdCtrl.text) ?? 5),
                  unitCost: Value(double.tryParse(costCtrl.text) ?? 0),
                  category: Value(catCtrl.text),
                ),
              );
              final initStock = double.tryParse(stockCtrl.text) ?? 0;
              if (initStock > 0) {
                await db.inventoryDao.adjustStock(
                    id, initStock, 'in',
                    notes: 'Initial stock');
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class _InventoryRow extends ConsumerWidget {
  final InventoryItem item;
  const _InventoryRow({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLow = item.currentStock <= item.lowStockThreshold;
    final stockColor = isLow ? AppTheme.danger : AppTheme.secondary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14)),
                if (isLow)
                  const Text('Low stock',
                      style: TextStyle(
                          color: AppTheme.danger, fontSize: 11)),
              ],
            ),
          ),
          Expanded(
            child: Text(item.category,
                style:
                    const TextStyle(color: Colors.white54, fontSize: 12)),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  '${item.currentStock.toStringAsFixed(1)} ${item.unit}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: stockColor, fontWeight: FontWeight.w700),
                ),
                Text(
                  'min: ${item.lowStockThreshold.toStringAsFixed(0)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white38, fontSize: 10),
                ),
              ],
            ),
          ),
          Expanded(
            child: Text(
              'AED ${item.unitCost.toStringAsFixed(2)}',
              textAlign: TextAlign.end,
              style:
                  const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          SizedBox(
            width: 128,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: const Icon(Icons.add_circle_outline,
                      color: AppTheme.secondary, size: 20),
                  tooltip: 'Stock In',
                  onPressed: () => _adjust(context, ref, true),
                ),
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline,
                      color: AppTheme.danger, size: 20),
                  tooltip: 'Stock Out',
                  onPressed: () => _adjust(context, ref, false),
                ),
                IconButton(
                  icon: const Icon(Icons.report_problem_outlined,
                      color: Colors.orange, size: 20),
                  tooltip: 'Log Waste',
                  onPressed: () => _logWaste(context, ref),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _adjust(BuildContext context, WidgetRef ref, bool isIn) {
    final ctrl = TextEditingController();
    final notesCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text(isIn ? 'Stock In — ${item.name}' : 'Stock Out — ${item.name}'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            decoration:
                InputDecoration(labelText: 'Quantity (${item.unit})'),
          ),
          const SizedBox(height: 10),
          TextField(
              controller: notesCtrl,
              decoration: const InputDecoration(labelText: 'Notes (optional)')),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: isIn ? AppTheme.secondary : AppTheme.danger),
            onPressed: () async {
              final qty = double.tryParse(ctrl.text);
              if (qty == null || qty <= 0) return;
              await ref.read(dbProvider).inventoryDao.adjustStock(
                    item.id,
                    isIn ? qty : -qty,
                    isIn ? 'in' : 'out',
                    notes:
                        notesCtrl.text.isEmpty ? null : notesCtrl.text,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(isIn ? 'Add Stock' : 'Remove Stock'),
          ),
        ],
      ),
    );
  }

  void _logWaste(BuildContext context, WidgetRef ref) {
    final ctrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text('Log Waste — ${item.name}'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            decoration:
                InputDecoration(labelText: 'Quantity (${item.unit})'),
          ),
          const SizedBox(height: 10),
          TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                  labelText: 'Reason (e.g. spoiled, dropped)')),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            onPressed: () async {
              final qty = double.tryParse(ctrl.text);
              if (qty == null || qty <= 0 || reasonCtrl.text.trim().isEmpty) {
                return;
              }
              await ref.read(dbProvider).inventoryDao.adjustStock(
                    item.id,
                    -qty,
                    'waste',
                    notes: reasonCtrl.text.trim(),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Log Waste'),
          ),
        ],
      ),
    );
  }
}

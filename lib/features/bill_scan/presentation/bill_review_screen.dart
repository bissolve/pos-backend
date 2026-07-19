import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../main.dart';
import '../../inventory/providers/inventory_provider.dart';
import '../services/bill_scan_api_service.dart';

class _ReviewRow {
  final TextEditingController nameCtrl;
  final TextEditingController qtyCtrl;
  final double? confidence;
  bool included = true;
  int? matchedInventoryItemId; // null = create a new inventory item

  _ReviewRow({required this.nameCtrl, required this.qtyCtrl, this.confidence});
}

class BillReviewScreen extends ConsumerStatefulWidget {
  final List<ParsedLineItem> parsedItems;
  const BillReviewScreen({super.key, required this.parsedItems});

  @override
  ConsumerState<BillReviewScreen> createState() => _BillReviewScreenState();
}

class _BillReviewScreenState extends ConsumerState<BillReviewScreen> {
  late final List<_ReviewRow> _rows;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _rows = widget.parsedItems
        .map((p) => _ReviewRow(
              nameCtrl: TextEditingController(text: p.name),
              qtyCtrl: TextEditingController(
                  text: p.quantity == p.quantity.roundToDouble()
                      ? p.quantity.toInt().toString()
                      : p.quantity.toString()),
              confidence: p.confidence,
            ))
        .toList();
  }

  @override
  void dispose() {
    for (final row in _rows) {
      row.nameCtrl.dispose();
      row.qtyCtrl.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inventoryAsync = ref.watch(inventoryStreamProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Review Scanned Items'),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.check, size: 18),
            label: const Text('Confirm & Add'),
            onPressed: _saving ? null : () => _confirm(context, ref),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: inventoryAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (invItems) {
          if (_rows.isEmpty) {
            return const Center(
              child: Text('No items detected — try a clearer photo',
                  style: TextStyle(color: Colors.white38)),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: _rows.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (ctx, i) {
              final row = _rows[i];
              final lowConfidence =
                  row.confidence != null && row.confidence! < 70;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Checkbox(
                      value: row.included,
                      onChanged: (v) =>
                          setState(() => row.included = v ?? false),
                    ),
                    if (lowConfidence)
                      const Padding(
                        padding: EdgeInsets.only(right: 6),
                        child: Tooltip(
                          message: 'Low OCR confidence — please double-check',
                          child: Icon(Icons.warning_amber_rounded,
                              color: AppTheme.warning, size: 18),
                        ),
                      ),
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: row.nameCtrl,
                        decoration: const InputDecoration(labelText: 'Item'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 80,
                      child: TextField(
                        controller: row.qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Qty'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<int?>(
                        initialValue: row.matchedInventoryItemId,
                        dropdownColor: AppTheme.surfaceVariant,
                        isExpanded: true,
                        decoration:
                            const InputDecoration(labelText: 'Match'),
                        items: [
                          const DropdownMenuItem<int?>(
                              value: null, child: Text('— Create new —')),
                          ...invItems.map((i) => DropdownMenuItem<int?>(
                              value: i.id,
                              child: Text(i.name,
                                  overflow: TextOverflow.ellipsis))),
                        ],
                        onChanged: (v) =>
                            setState(() => row.matchedInventoryItemId = v),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _confirm(BuildContext context, WidgetRef ref) async {
    setState(() => _saving = true);
    final db = ref.read(dbProvider);
    var addedCount = 0;

    for (final row in _rows) {
      if (!row.included) continue;
      final name = row.nameCtrl.text.trim();
      final qty = double.tryParse(row.qtyCtrl.text) ?? 0;
      if (name.isEmpty || qty <= 0) continue;

      var itemId = row.matchedInventoryItemId;
      itemId ??= await db.inventoryDao.insertItem(
        InventoryItemsCompanion.insert(name: name),
      );
      await db.inventoryDao.adjustStock(itemId, qty, 'in',
          notes: 'Bill scan import');
      addedCount++;
    }

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('$addedCount item(s) added to inventory'),
      backgroundColor: AppTheme.secondary,
    ));
    Navigator.of(context).pop();
  }
}

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../main.dart';
import '../../menu/providers/menu_provider.dart';
import '../providers/ordering_provider.dart';

class OrderScreen extends ConsumerStatefulWidget {
  final int tableId;
  final int tableNumber;

  const OrderScreen(
      {super.key, required this.tableId, required this.tableNumber});

  @override
  ConsumerState<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends ConsumerState<OrderScreen> {
  int? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    _loadExistingOrder();
  }

  Future<void> _loadExistingOrder() async {
    final db = ref.read(dbProvider);
    final existing =
        await db.ordersDao.getActiveOrderForTable(widget.tableId);
    if (existing != null) {
      ref.read(cartProvider.notifier).setExistingOrder(existing.id);
      final items = await db.ordersDao.getOrderItems(existing.id);
      for (final item in items) {
        final mods = await db.ordersDao.getItemModifiers(item.id);
        ref.read(cartProvider.notifier).addItem(CartItem(
              menuItemId: item.menuItemId ?? 0,
              name: item.name,
              unitPrice: item.unitPrice,
              vatRate: item.vatRate,
              quantity: item.quantity,
              modifiers: mods
                  .map((m) => CartItemModifier(
                      name: m.name, priceAdjustment: m.priceAdjustment))
                  .toList(),
              notes: item.notes,
            ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final itemsAsync =
        ref.watch(menuItemsProvider(_selectedCategoryId));
    final cart = ref.watch(cartProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            ref.read(cartProvider.notifier).clear();
            context.pop();
          },
        ),
        title: Text('Table ${widget.tableNumber}  •  New Order'),
        actions: [
          if (!cart.isEmpty)
            TextButton.icon(
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Clear'),
              style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
              onPressed: () => ref.read(cartProvider.notifier).clear(),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Row(
        children: [
          // ── Left: Category rail ──────────────────────────────
          Container(
            width: 110,
            color: AppTheme.surfaceVariant,
            child: categoriesAsync.when(
              loading: () => const SizedBox(),
              error: (e, _) => const SizedBox(),
              data: (cats) => ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: cats.map((c) {
                  final sel = _selectedCategoryId == c.id;
                  return GestureDetector(
                    onTap: () =>
                        setState(() => _selectedCategoryId = c.id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 10),
                      decoration: BoxDecoration(
                        color: sel
                            ? AppTheme.primary.withValues(alpha: 0.2)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: sel
                            ? Border.all(
                                color: AppTheme.primary
                                    .withValues(alpha: 0.5))
                            : null,
                      ),
                      child: Column(
                        children: [
                          Text(c.emoji,
                              style: const TextStyle(fontSize: 22)),
                          const SizedBox(height: 4),
                          Text(
                            c.name,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: sel
                                  ? FontWeight.w700
                                  : FontWeight.normal,
                              color:
                                  sel ? AppTheme.primary : Colors.white60,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // ── Centre: Menu items ───────────────────────────────
          Expanded(
            child: itemsAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (items) {
                final available =
                    items.where((i) => i.isAvailable).toList();
                if (available.isEmpty) {
                  return const Center(
                    child: Text('Select a category',
                        style: TextStyle(color: Colors.white38)),
                  );
                }
                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.1,
                  ),
                  itemCount: available.length,
                  itemBuilder: (ctx, i) =>
                      _MenuItemCard(item: available[i]),
                );
              },
            ),
          ),

          // ── Right: Cart ──────────────────────────────────────
          Container(
            width: 320,
            color: AppTheme.surface,
            child: _CartPanel(
              tableId: widget.tableId,
              tableNumber: widget.tableNumber,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Menu item card ────────────────────────────────────────────────────────────

class _MenuItemCard extends ConsumerWidget {
  final MenuItem item;
  const _MenuItemCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () => ref.read(cartProvider.notifier).addItem(CartItem(
            menuItemId: item.id,
            name: item.name,
            unitPrice: item.price,
            vatRate: item.vatRate,
          )),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: Colors.white.withValues(alpha: 0.06), width: 1),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              item.name,
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 14),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (item.description != null && item.description!.isNotEmpty)
              Text(
                item.description!,
                style:
                    const TextStyle(color: Colors.white38, fontSize: 11),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'AED ${item.price.toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: AppTheme.secondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 18),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Cart panel ────────────────────────────────────────────────────────────────

class _CartPanel extends ConsumerWidget {
  final int tableId;
  final int tableNumber;
  const _CartPanel({required this.tableId, required this.tableNumber});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final aed = NumberFormat.currency(symbol: 'AED ', decimalDigits: 2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(
            children: [
              const Icon(Icons.shopping_cart_outlined,
                  color: AppTheme.primary, size: 20),
              const SizedBox(width: 8),
              Text('Table $tableNumber',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15)),
              const Spacer(),
              Text('${cart.items.length} items',
                  style: const TextStyle(
                      color: Colors.white54, fontSize: 12)),
            ],
          ),
        ),
        // Channel selector
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.surfaceVariant,
              borderRadius: BorderRadius.circular(10),
            ),
            child: DropdownButton<String>(
              value: cart.channel,
              isExpanded: true,
              underline: const SizedBox(),
              dropdownColor: AppTheme.surfaceVariant,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              hint: const Text('Order Type',
                  style: TextStyle(color: Colors.white54, fontSize: 13)),
              items: const [
                DropdownMenuItem(
                    value: 'in_house',
                    child: Text('🍽️  Dine-In')),
                DropdownMenuItem(
                    value: 'car_delivery',
                    child: Text('🚗  Car Delivery')),
                DropdownMenuItem(
                    value: 'takeaway',
                    child: Text('🥡  Takeaway')),
                DropdownMenuItem(
                    value: 'phone',
                    child: Text('📞  Phone Order')),
              ],
              onChanged: (v) =>
                  ref.read(cartProvider.notifier).setChannel(v!),
            ),
          ),
        ),
        const Divider(height: 1),

        // Items
        Expanded(
          child: cart.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_shopping_cart,
                          size: 40, color: Colors.white24),
                      SizedBox(height: 8),
                      Text('Tap items to add',
                          style: TextStyle(color: Colors.white38)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: cart.items.length,
                  itemBuilder: (ctx, i) {
                    final item = cart.items[i];
                    return _CartItemRow(item: item, index: i);
                  },
                ),
        ),

        const Divider(height: 1),

        // Totals
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Subtotal',
                      style: TextStyle(color: Colors.white54)),
                  Text(aed.format(cart.subtotal),
                      style: const TextStyle(color: Colors.white70)),
                ],
              ),
              if (cart.discountAmount > 0) ...[
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Discount',
                        style: TextStyle(color: AppTheme.danger)),
                    Text('- ${aed.format(cart.discountAmount)}',
                        style: const TextStyle(color: AppTheme.danger)),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('TOTAL',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 16)),
                  Text(aed.format(cart.total),
                      style: const TextStyle(
                          color: AppTheme.secondary,
                          fontWeight: FontWeight.w800,
                          fontSize: 18)),
                ],
              ),
              const SizedBox(height: 14),
              if (!cart.isEmpty)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () =>
                            _saveOrder(context, ref, sendToKds: false),
                        child: const Text('Save Order'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.kitchen, size: 16),
                        label: const Text('Send to KDS'),
                        onPressed: () =>
                            _saveOrder(context, ref, sendToKds: true),
                      ),
                    ),
                  ],
                ),
              if (!cart.isEmpty) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.payments_outlined, size: 16),
                    label: const Text('Checkout & Pay'),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.secondary),
                    onPressed: () => _checkout(context, ref),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _saveOrder(BuildContext context, WidgetRef ref,
      {required bool sendToKds}) async {
    final db = ref.read(dbProvider);
    final cart = ref.read(cartProvider);
    if (cart.isEmpty) return;

    final orderType = switch (cart.channel) {
      'car_delivery' => 'delivery',
      'takeaway' => 'takeaway',
      _ => 'dine_in',
    };

    final orderId = cart.existingOrderId ??
        await db.ordersDao.insertOrder(OrdersCompanion.insert(
          orderNumber: '#${DateTime.now().millisecondsSinceEpoch % 10000}',
          tableId: Value(tableId),
          channel: Value(cart.channel),
          type: Value(orderType),
          status: Value(sendToKds ? 'confirmed' : 'pending'),
        ));

    if (cart.existingOrderId != null && sendToKds) {
      await db.ordersDao.updateOrderStatus(orderId, 'confirmed');
    }

    for (final cartItem in cart.items) {
      final itemId = await db.ordersDao.insertOrderItem(
        OrderItemsCompanion.insert(
          orderId: orderId,
          menuItemId: Value(cartItem.menuItemId),
          name: cartItem.name,
          unitPrice: cartItem.unitPrice,
          quantity: Value(cartItem.quantity),
          vatRate: Value(cartItem.vatRate),
          notes: Value(cartItem.notes),
        ),
      );
      for (final mod in cartItem.modifiers) {
        await db.ordersDao.insertItemModifier(
          OrderItemModifiersCompanion.insert(
            orderItemId: itemId,
            name: mod.name,
            priceAdjustment: Value(mod.priceAdjustment),
          ),
        );
      }
    }

    await db.tablesDao.setTableStatus(tableId, 'occupied', orderId: orderId);
    ref.read(cartProvider.notifier).clear();

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(sendToKds
            ? 'Order sent to kitchen!'
            : 'Order saved.'),
        backgroundColor: AppTheme.secondary,
      ));
      context.pop();
    }
  }

  Future<void> _checkout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Select Payment Method'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _PayBtn('cash', Icons.payments_outlined, 'Cash', ctx),
            const SizedBox(height: 8),
            _PayBtn('card', Icons.credit_card, 'Card', ctx),
            const SizedBox(height: 8),
            _PayBtn('apple_pay', Icons.phone_iphone, 'Apple Pay', ctx),
          ],
        ),
      ),
    );
    if (confirmed == null || !context.mounted) return;

    await _saveOrder(context, ref, sendToKds: false);
    final db = ref.read(dbProvider);
    final active =
        await db.ordersDao.getActiveOrderForTable(tableId);
    if (active != null) {
      await db.ordersDao.markOrderPaid(active.id, confirmed);
      await db.tablesDao.setTableStatus(tableId, 'available');
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Payment complete! Table is now available.'),
        backgroundColor: AppTheme.secondary,
      ));
      context.pop();
    }
  }
}

class _PayBtn extends StatelessWidget {
  final String value;
  final IconData icon;
  final String label;
  final BuildContext ctx;
  const _PayBtn(this.value, this.icon, this.label, this.ctx);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        icon: Icon(icon),
        label: Text(label),
        onPressed: () => Navigator.pop(ctx, value),
      ),
    );
  }
}

class _CartItemRow extends ConsumerWidget {
  final CartItem item;
  final int index;
  const _CartItemRow({required this.item, required this.index});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(cartProvider.notifier);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: Row(
        children: [
          // Qty controls
          Row(
            children: [
              _QtyBtn(
                  icon: Icons.remove,
                  onTap: () => notifier.decrementItem(index)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  '${item.quantity}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
              _QtyBtn(
                  icon: Icons.add,
                  onTap: () => notifier.incrementItem(index)),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(item.name,
                style: const TextStyle(fontSize: 13),
                overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: 8),
          Text(
            'AED ${item.lineTotal.toStringAsFixed(2)}',
            style: const TextStyle(
                color: Colors.white70, fontSize: 12),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 16, color: Colors.white38),
            onPressed: () => notifier.removeItem(index),
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.only(left: 6),
          ),
        ],
      ),
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _QtyBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: AppTheme.surfaceVariant,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, size: 14, color: Colors.white70),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../main.dart';
import '../../printing/providers/printer_provider.dart';
import '../../printing/services/ticket_builder.dart';
import '../../sync/presentation/backend_connect_dialog.dart';
import '../../sync/providers/backend_sync_provider.dart';
import '../../webhook/providers/webhook_provider.dart';
import '../providers/ordering_provider.dart';

class OrdersListScreen extends ConsumerWidget {
  const OrdersListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(allOrdersProvider);
    final webhook = ref.watch(webhookProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('All Orders'),
        actions: [
          _SyncButton(),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // ── Backend sync banner ───────────────────────────────────
          _BackendSyncBanner(),
          // ── Webhook API banner ────────────────────────────────────
          _WebhookBanner(
            state: webhook,
            onToggle: () => ref.read(webhookProvider.notifier).toggle(),
          ),
          // ── Orders list ──────────────────────────────────────────
          Expanded(
            child: ordersAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (orders) {
                if (orders.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.receipt_long,
                            size: 64, color: Colors.white24),
                        SizedBox(height: 16),
                        Text('No orders yet',
                            style: TextStyle(color: Colors.white38)),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: orders.length,
                  itemBuilder: (ctx, i) => _OrderTile(order: orders[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderTile extends ConsumerWidget {
  final Order order;
  const _OrderTile({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = _statusColor(order.status);
    final timeFmt = DateFormat('HH:mm');

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              order.orderNumber,
              style: TextStyle(
                color: statusColor,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ),
        title: Row(
          children: [
            Text(
              order.customerName ?? (order.tableId != null ? 'Table ${order.tableId}' : 'Takeaway'),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 8),
            _ChannelBadge(channel: order.channel),
          ],
        ),
        subtitle: Text(
          '${order.type.replaceAll('_', ' ')}  •  ${timeFmt.format(order.createdAt)}',
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                order.status.toUpperCase(),
                style: TextStyle(
                  color: statusColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 4),
            if (order.isPaid)
              const Icon(Icons.check_circle,
                  color: AppTheme.secondary, size: 16),
          ],
        ),
        onTap: () => _showOrderDetail(context, ref),
      ),
    );
  }

  void _showOrderDetail(BuildContext context, WidgetRef ref) async {
    final db = ref.read(dbProvider);
    final items = await db.ordersDao.getOrderItems(order.id);

    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (ctx, scroll) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Order ${order.orderNumber}',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  if (order.isPaid)
                    IconButton(
                      icon: const Icon(Icons.print_outlined),
                      tooltip: 'Print Receipt',
                      onPressed: () =>
                          _printReceipt(context, ref, order, items),
                    ),
                  if (!order.isPaid)
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.secondary),
                      onPressed: () async {
                        await db.ordersDao.markOrderPaid(order.id, 'cash');
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text('Mark Paid'),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  controller: scroll,
                  children: items
                      .map((item) => ListTile(
                            dense: true,
                            leading: Text('${item.quantity}×',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primary)),
                            title: Text(item.name),
                            trailing: Text(
                              'AED ${(item.unitPrice * item.quantity * (1 + item.vatRate)).toStringAsFixed(2)}',
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 13),
                            ),
                          ))
                      .toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _printReceipt(BuildContext context, WidgetRef ref, Order o,
      List<OrderItem> items) async {
    if (!ref.read(printerProvider).connected) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content:
            Text('No printer connected — set one up in Printer Settings.'),
        backgroundColor: AppTheme.warning,
      ));
      return;
    }
    final bytes = await TicketBuilder.buildBill(
      orderNumber: o.orderNumber,
      tableLabel: o.tableId != null ? 'Table ${o.tableId}' : 'Delivery',
      items: items
          .map((i) => BillItem(
              name: i.name,
              quantity: i.quantity,
              unitPrice: i.unitPrice,
              vatRate: i.vatRate))
          .toList(),
      discountAmount: o.discountAmount,
      deliveryFee: o.deliveryFee,
      paymentMethod: o.paymentMethod ?? 'cash',
    );
    final ok = await ref.read(printerServiceProvider).printBytes(bytes);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok
            ? 'Receipt sent to printer'
            : 'Print failed — check printer connection'),
        backgroundColor: ok ? AppTheme.secondary : AppTheme.danger,
      ));
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'pending':
        return AppTheme.warning;
      case 'confirmed':
        return AppTheme.primary;
      case 'preparing':
        return const Color(0xFFFF8C00);
      case 'ready':
        return AppTheme.secondary;
      case 'completed':
        return Colors.white38;
      case 'cancelled':
        return AppTheme.danger;
      default:
        return Colors.white54;
    }
  }
}

class _ChannelBadge extends StatelessWidget {
  final String channel;
  const _ChannelBadge({required this.channel});

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (channel) {
      'talabat' => (AppTheme.channelTalabat, 'Talabat'),
      'zomato' => (AppTheme.channelZomato, 'Zomato'),
      'uber_eats' => (AppTheme.channelUberEats, 'Uber Eats'),
      'deliveroo' => (AppTheme.channelDeliveroo, 'Deliveroo'),
      'noon_food' => (AppTheme.channelNoonFood, 'Noon'),
      'car_delivery' => (AppTheme.channelCarDelivery, '🚗 Car Delivery'),
      'phone' => (AppTheme.channelPhone, '📞 Phone'),
      'webhook' => (AppTheme.channelWebhook, '🔗 API'),
      _ => (AppTheme.channelInHouse, 'In-House'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }
}

// ── Webhook status banner ─────────────────────────────────────────────────────

// ── Backend Sync Button (AppBar action) ──────────────────────────────────────

class _SyncButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(backendSyncProvider);

    return Stack(
      alignment: Alignment.topRight,
      children: [
        IconButton(
          tooltip: sync.isConnected ? 'Sync to backend' : 'Connect backend',
          icon: sync.isSyncing
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  sync.isConnected ? Icons.cloud_sync : Icons.cloud_off,
                  color: sync.isConnected ? Colors.greenAccent : Colors.white38,
                ),
          onPressed: () {
            if (sync.isConnected && !sync.isSyncing) {
              ref.read(backendSyncProvider.notifier).sync();
            } else if (!sync.isSyncing) {
              showDialog(
                context: context,
                builder: (_) => const BackendConnectDialog(),
              );
            }
          },
          onLongPress: () => showDialog(
            context: context,
            builder: (_) => const BackendConnectDialog(),
          ),
        ),
        if (sync.pendingCount > 0)
          Positioned(
            top: 6,
            right: 6,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: Colors.orange,
                shape: BoxShape.circle,
              ),
              child: Text(
                sync.pendingCount > 9 ? '9+' : '${sync.pendingCount}',
                style: const TextStyle(fontSize: 9, color: Colors.white),
              ),
            ),
          ),
      ],
    );
  }
}

// ── Backend Sync Status Banner ────────────────────────────────────────────────

class _BackendSyncBanner extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(backendSyncProvider);

    final msg = sync.lastError ?? sync.lastMessage;
    if (msg == null) return const SizedBox.shrink();

    final isError = sync.lastError != null;
    return Material(
      color: isError
          ? Colors.red.withValues(alpha: 0.15)
          : Colors.green.withValues(alpha: 0.15),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              size: 16,
              color: isError ? Colors.redAccent : Colors.greenAccent,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                msg,
                style: TextStyle(
                  fontSize: 12,
                  color: isError ? Colors.redAccent : Colors.greenAccent,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 14),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () =>
                  ref.read(backendSyncProvider.notifier).refreshPendingCount(),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Webhook Banner ────────────────────────────────────────────────────────────

class _WebhookBanner extends StatelessWidget {
  final WebhookState state;
  final VoidCallback onToggle;
  const _WebhookBanner({required this.state, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final url = 'http://localhost:${state.port}/api/orders';
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      color: state.isRunning
          ? AppTheme.channelWebhook.withValues(alpha: 0.08)
          : AppTheme.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(
            state.isRunning ? Icons.wifi_tethering : Icons.wifi_tethering_off,
            color: state.isRunning
                ? AppTheme.channelWebhook
                : Colors.white38,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: state.isRunning
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Text('Webhook API  ',
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: AppTheme.channelWebhook)),
                        Text(
                          '${state.ordersReceived} orders received',
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 11),
                        ),
                      ]),
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: url));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('URL copied to clipboard'),
                                duration: Duration(seconds: 2)),
                          );
                        },
                        child: Text(
                          url,
                          style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                              decoration: TextDecoration.underline),
                        ),
                      ),
                    ],
                  )
                : const Text(
                    'Webhook API  •  Start to accept automation orders',
                    style: TextStyle(color: Colors.white38, fontSize: 12),
                  ),
          ),
          const SizedBox(width: 10),
          TextButton(
            onPressed: onToggle,
            style: TextButton.styleFrom(
              foregroundColor: state.isRunning
                  ? AppTheme.danger
                  : AppTheme.channelWebhook,
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            ),
            child: Text(state.isRunning ? 'Stop' : 'Start API'),
          ),
          IconButton(
            icon: const Icon(Icons.help_outline, size: 16, color: Colors.white38),
            tooltip: 'POST JSON to the URL:\n'
                '{\n'
                '  "channel": "car_delivery",\n'
                '  "customer_name": "Ahmed",\n'
                '  "items": [{"name": "Shawarma", "price": 30, "quantity": 2}]\n'
                '}',
            onPressed: () => showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                backgroundColor: AppTheme.surface,
                title: const Text('Webhook API Usage'),
                content: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Send a POST request to:',
                          style: TextStyle(color: Colors.white54)),
                      const SizedBox(height: 4),
                      SelectableText(url,
                          style: const TextStyle(
                              color: AppTheme.channelWebhook,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 16),
                      const Text('Example body (JSON):',
                          style: TextStyle(color: Colors.white54)),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceVariant,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const SelectableText(
                          '{\n'
                          '  "channel": "car_delivery",\n'
                          '  "customer_name": "Ahmed Hassan",\n'
                          '  "customer_phone": "0501234567",\n'
                          '  "notes": "Extra sauce",\n'
                          '  "items": [\n'
                          '    {"name": "Shawarma", "price": 30, "quantity": 2},\n'
                          '    {"name": "Hummus",   "price": 15, "quantity": 1}\n'
                          '  ]\n'
                          '}',
                          style: TextStyle(fontSize: 12, color: Colors.white70),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Channels: in_house · car_delivery · takeaway · phone · talabat · zomato',
                        style: TextStyle(color: Colors.white38, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Close')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

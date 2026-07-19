import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../main.dart';
import '../../ordering/providers/ordering_provider.dart';

class KdsScreen extends ConsumerWidget {
  const KdsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(activeOrdersProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF020617),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        title: const Row(
          children: [
            Icon(Icons.kitchen, color: AppTheme.primary, size: 20),
            SizedBox(width: 10),
            Text(
              'KITCHEN DISPLAY SYSTEM',
              style: TextStyle(
                  fontWeight: FontWeight.w900, letterSpacing: 1.2),
            ),
          ],
        ),
        actions: [
          ordersAsync.when(
            data: (orders) => Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(children: [
                    const CircleAvatar(
                        radius: 4, backgroundColor: Colors.greenAccent),
                    const SizedBox(width: 6),
                    Text(
                      'ACTIVE: ${orders.length}',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.greenAccent),
                    ),
                  ]),
                ),
              ),
            ),
            loading: () => const SizedBox(),
            error: (_, __) => const SizedBox(),
          ),
        ],
      ),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (orders) {
          if (orders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long,
                      size: 64, color: Colors.blueGrey.shade700),
                  const SizedBox(height: 16),
                  Text('No active orders',
                      style: TextStyle(
                          fontSize: 16,
                          color: Colors.blueGrey.shade400,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('New orders will appear here automatically.',
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.blueGrey.shade600)),
                ],
              ),
            );
          }
          return LayoutBuilder(builder: (ctx, constraints) {
            int cols = 3;
            if (constraints.maxWidth < 600) cols = 1;
            if (constraints.maxWidth < 960) cols = 2;
            if (constraints.maxWidth >= 1280) cols = 4;
            return GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 0.8,
              ),
              itemCount: orders.length,
              itemBuilder: (ctx, i) => _KdsCard(order: orders[i]),
            );
          });
        },
      ),
    );
  }
}

class _KdsCard extends ConsumerStatefulWidget {
  final Order order;
  const _KdsCard({required this.order});

  @override
  ConsumerState<_KdsCard> createState() => _KdsCardState();
}

class _KdsCardState extends ConsumerState<_KdsCard> {
  late Timer _timer;
  late Duration _elapsed;

  @override
  void initState() {
    super.initState();
    _elapsed = DateTime.now().difference(widget.order.createdAt);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() =>
            _elapsed = DateTime.now().difference(widget.order.createdAt));
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Color get _statusColor {
    switch (widget.order.status) {
      case 'pending':
        return AppTheme.warning;
      case 'confirmed':
        return AppTheme.primary;
      case 'preparing':
        return const Color(0xFFFF8C00);
      case 'ready':
        return AppTheme.secondary;
      default:
        return Colors.white38;
    }
  }

  bool get _isDelayed => _elapsed.inMinutes >= 15;

  String _fmt(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final db = ref.read(dbProvider);

    return FutureBuilder<List<OrderItem>>(
      future: db.ordersDao.getOrderItems(widget.order.id),
      builder: (ctx, snap) {
        final items = snap.data ?? [];
        return Card(
          color: const Color(0xFF0F172A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: _isDelayed
                  ? AppTheme.danger
                  : _statusColor.withValues(alpha: 0.4),
              width: _isDelayed ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.15),
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.order.orderNumber,
                          style: TextStyle(
                            color: _statusColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          widget.order.channel.toUpperCase(),
                          style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 10,
                              letterSpacing: 1),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _isDelayed
                            ? AppTheme.danger.withValues(alpha: 0.3)
                            : Colors.black26,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(children: [
                        const Icon(Icons.timer,
                            size: 13, color: Colors.white70),
                        const SizedBox(width: 4),
                        Text(_fmt(_elapsed),
                            style: TextStyle(
                              color: _isDelayed
                                  ? AppTheme.danger
                                  : Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            )),
                      ]),
                    ),
                  ],
                ),
              ),

              // Items
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  children: items
                      .map((item) => Padding(
                            padding:
                                const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primary
                                        .withValues(alpha: 0.2),
                                    borderRadius:
                                        BorderRadius.circular(4),
                                  ),
                                  child: Text('${item.quantity}×',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                          color: AppTheme.primary)),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(item.name,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13)),
                                      if (item.notes != null &&
                                          item.notes!.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                              top: 2),
                                          child: Text(
                                              'Note: "${item.notes}"',
                                              style: const TextStyle(
                                                  color: AppTheme.warning,
                                                  fontSize: 11,
                                                  fontStyle:
                                                      FontStyle.italic)),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ))
                      .toList(),
                ),
              ),

              // Actions
              Padding(
                padding: const EdgeInsets.all(10),
                child: _ActionButton(
                    order: widget.order, statusColor: _statusColor),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ActionButton extends ConsumerWidget {
  final Order order;
  final Color statusColor;
  const _ActionButton(
      {required this.order, required this.statusColor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.read(dbProvider);

    switch (order.status) {
      case 'pending':
      case 'confirmed':
        return ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              padding: const EdgeInsets.symmetric(vertical: 12)),
          icon: const Icon(Icons.play_arrow, size: 16),
          label: const Text('START PREP',
              style: TextStyle(fontWeight: FontWeight.w700)),
          onPressed: () async {
            await db.ordersDao.updateOrderStatus(order.id, 'preparing');
          },
        );
      case 'preparing':
        return ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.secondary,
              padding: const EdgeInsets.symmetric(vertical: 12)),
          icon: const Icon(Icons.check, size: 16),
          label: const Text('MARK READY',
              style: TextStyle(fontWeight: FontWeight.w700)),
          onPressed: () async {
            await db.ordersDao.updateOrderStatus(order.id, 'ready');
          },
        );
      case 'ready':
        return ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              padding: const EdgeInsets.symmetric(vertical: 12)),
          icon: const Icon(Icons.done_all, size: 16),
          label: const Text('SERVED',
              style: TextStyle(fontWeight: FontWeight.w700)),
          onPressed: () async {
            await db.ordersDao.updateOrderStatus(order.id, 'completed');
          },
        );
      default:
        return const SizedBox.shrink();
    }
  }
}

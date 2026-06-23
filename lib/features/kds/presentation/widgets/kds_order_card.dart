import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../features/orders/models/pos_order.dart';
import '../../providers/kds_provider.dart';

class KdsOrderCard extends ConsumerStatefulWidget {
  final PosOrder order;

  const KdsOrderCard({
    Key? key,
    required this.order,
  }) : super(key: key);

  @override
  ConsumerState<KdsOrderCard> createState() => _KdsOrderCardState();
}

class _KdsOrderCardState extends ConsumerState<KdsOrderCard> {
  late Timer _timer;
  late Duration _elapsed;

  @override
  void initState() {
    super.initState();
    _elapsed = DateTime.now().difference(widget.order.createdAt);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _elapsed = DateTime.now().difference(widget.order.createdAt);
        });
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  /// Get color corresponding to Order Channel.
  /// Mapped strictly according to business requirements: Talabat = Blue, Zomato = Red, In-house = Green
  Color _getChannelColor(OrderChannel channel) {
    switch (channel) {
      case OrderChannel.inHouse:
        return const Color(0xFF2E7D32); // Deep Green
      case OrderChannel.talabat:
        return const Color(0xFF1976D2); // Material Blue
      case OrderChannel.zomato:
        return const Color(0xFFD32F2F); // Crimson Red
      case OrderChannel.uberEats:
        return const Color(0xFF142328); // Uber Eats dark
      case OrderChannel.deliveroo:
        return const Color(0xFF00B1A7); // Teal
      case OrderChannel.noonFood:
        return const Color(0xFFFFB300); // Amber/Yellow
      case OrderChannel.website:
        return const Color(0xFF7B1FA2); // Purple
      case OrderChannel.phone:
        return const Color(0xFFE65100); // Orange
    }
  }

  /// Formats elapsed time as MM:SS
  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final channelColor = _getChannelColor(widget.order.channel);
    
    // An order is marked "warning/alert" if it is pending or preparing and exceeds 15 minutes
    final isDelayed = (widget.order.status == OrderStatus.pending ||
            widget.order.status == OrderStatus.confirmed ||
            widget.order.status == OrderStatus.preparing) &&
        _elapsed.inMinutes >= 15;

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isDelayed ? Colors.red : Colors.grey.withOpacity(0.2),
          width: isDelayed ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Header with Channel Tag & Timer
          Container(
            color: channelColor,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '#${widget.order.id}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        widget.order.channel.displayName.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDelayed ? Colors.red.shade900 : Colors.black26,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.timer, size: 14, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(
                        _formatDuration(_elapsed),
                        style: TextStyle(
                          color: isDelayed ? Colors.white : Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                )
              ],
            ),
          ),

          // 2. Order Information Details
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                Icon(
                  widget.order.paymentMethod == PaymentMethod.platformPrepaid
                      ? Icons.credit_card
                      : Icons.payments,
                  size: 16,
                  color: Colors.grey.shade600,
                ),
                const SizedBox(width: 4),
                Text(
                  widget.order.paymentMethod.displayName,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                if (widget.order.customer != null) ...[
                  Icon(Icons.person, size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Text(
                    widget.order.customer!.name,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ]
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1),

          // 3. List of Items
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: widget.order.items.length,
              itemBuilder: (context, index) {
                final item = widget.order.items[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '${item.quantity}x',
                              style: TextStyle(
                                color: theme.colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                      
                      // Modifiers Rendering
                      if (item.modifiers.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(left: 32.0, top: 2.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: item.modifiers.map((mod) {
                              return Text(
                                '+ ${mod.name}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.deepOrangeAccent,
                                  fontStyle: FontStyle.italic,
                                  fontWeight: FontWeight.w500,
                                ),
                              );
                            }).toList(),
                          ),
                        ),

                      // Customer notes (highlighted in soft orange)
                      if (item.notes != null && item.notes!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(left: 32.0, top: 4.0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade50.withOpacity(0.1),
                              border: Border(left: BorderSide(color: Colors.amber.shade700, width: 2)),
                            ),
                            child: Text(
                              'Note: "${item.notes}"',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.amber.shade700,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),

          // 4. Action Buttons
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                // Start Prep / Complete / Serve actions
                Expanded(
                  child: _buildActionButton(context),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  icon: const Icon(Icons.close, color: Colors.red),
                  onPressed: () => _showCancelDialog(context),
                  tooltip: 'Cancel Order',
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  /// Builds appropriate action button based on the order's status
  Widget _buildActionButton(BuildContext context) {
    final notifier = ref.read(kdsOrdersProvider.notifier);

    switch (widget.order.status) {
      case OrderStatus.pending:
      case OrderStatus.confirmed:
        return ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blueGrey.shade800,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          icon: const Icon(Icons.play_arrow, size: 18),
          label: const Text('START PREP', style: TextStyle(fontWeight: FontWeight.bold)),
          onPressed: () {
            notifier.startPreparation(widget.order.id);
          },
        );
      case OrderStatus.preparing:
        return ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green.shade700,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          icon: const Icon(Icons.check, size: 18),
          label: const Text('MARK READY', style: TextStyle(fontWeight: FontWeight.bold)),
          onPressed: () async {
            await notifier.completePreparation(widget.order.id);
          },
        );
      case OrderStatus.ready:
        return ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.teal.shade800,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          icon: const Icon(Icons.done_all, size: 18),
          label: const Text('SERVE', style: TextStyle(fontWeight: FontWeight.bold)),
          onPressed: () {
            notifier.serveOrder(widget.order.id);
          },
        );
      default:
        return const SizedBox.shrink();
    }
  }

  /// Dialog to choose cancellation code and reject the order
  void _showCancelDialog(BuildContext context) {
    final notifier = ref.read(kdsOrdersProvider.notifier);
    final reasons = [
      {'code': 'OUT_OF_STOCK', 'label': 'Out of Stock'},
      {'code': 'KITCHEN_CLOSED', 'label': 'Kitchen Closed'},
      {'code': 'OVERLOADED', 'label': 'Kitchen Overloaded'},
      {'code': 'OTHER', 'label': 'Other Reason'},
    ];

    showDialog(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          title: Text('Reject/Cancel Order #${widget.order.id}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: reasons.map((reason) {
              return ListTile(
                title: Text(reason['label']!),
                trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                onTap: () {
                  notifier.cancelOrder(widget.order.id, reason['code']!, 'Cancelled from KDS Terminal');
                  Navigator.of(ctx).pop();
                },
              );
            }).toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('CLOSE'),
            )
          ],
        );
      },
    );
  }
}

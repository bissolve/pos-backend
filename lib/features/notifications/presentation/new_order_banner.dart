import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/order_notification_provider.dart';

/// Wraps the app shell and overlays transient "New Order" banner cards
/// top-right whenever a notification arrives — stays visible regardless of
/// which nav tab is active, unlike a per-screen banner.
class NewOrderBannerOverlay extends ConsumerStatefulWidget {
  final Widget child;
  const NewOrderBannerOverlay({super.key, required this.child});

  @override
  ConsumerState<NewOrderBannerOverlay> createState() => _NewOrderBannerOverlayState();
}

class _NewOrderBannerOverlayState extends ConsumerState<NewOrderBannerOverlay> {
  final List<OrderNotification> _visible = [];
  final Map<OrderNotification, Timer> _timers = {};

  @override
  void dispose() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    super.dispose();
  }

  void _show(OrderNotification n) {
    setState(() => _visible.insert(0, n));
    _timers[n] = Timer(const Duration(seconds: 7), () => _hide(n));
  }

  void _hide(OrderNotification n) {
    _timers.remove(n)?.cancel();
    if (mounted) setState(() => _visible.remove(n));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<OrderNotificationState>(orderNotificationProvider, (previous, next) {
      final prevFirst = previous?.recent.isNotEmpty == true ? previous!.recent.first : null;
      final nextFirst = next.recent.isNotEmpty ? next.recent.first : null;
      if (nextFirst != null && !identical(nextFirst, prevFirst)) {
        _show(nextFirst);
      }
    });

    return Stack(
      children: [
        widget.child,
        Positioned(
          top: 16,
          right: 16,
          width: 340,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: _visible
                .map((n) => _BannerCard(notification: n, onDismiss: () => _hide(n)))
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _BannerCard extends StatelessWidget {
  final OrderNotification notification;
  final VoidCallback onDismiss;
  const _BannerCard({required this.notification, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final channelLabel = switch (notification.channel) {
      'talabat' => '🛵 Talabat',
      'noon_food' => '🛍️ Noon',
      'car_delivery' => '🚗 Delivery',
      'webhook' => '🔗 Webhook',
      _ => notification.channel.replaceAll('_', ' '),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        elevation: 8,
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.secondary.withValues(alpha: 0.4)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.notifications_active, color: AppTheme.secondary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('New Order — $channelLabel',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 2),
                    Text(
                      [
                        notification.orderNumber,
                        if (notification.customerName != null) notification.customerName!,
                      ].join(' • '),
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    if (notification.total > 0) ...[
                      const SizedBox(height: 2),
                      Text(
                        'AED ${notification.total.toStringAsFixed(2)}',
                        style: const TextStyle(
                            color: AppTheme.secondary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 16, color: Colors.white38),
                onPressed: onDismiss,
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

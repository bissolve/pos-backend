import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../main.dart';
import '../../notifications/providers/order_notification_provider.dart';
import '../services/pos_webhook_server.dart';

class WebhookState {
  final bool isRunning;
  final int port;
  final int ordersReceived;
  final String? lastError;

  const WebhookState({
    this.isRunning = false,
    this.port = 8081,
    this.ordersReceived = 0,
    this.lastError,
  });

  WebhookState copyWith({
    bool? isRunning,
    int? port,
    int? ordersReceived,
    String? lastError,
  }) =>
      WebhookState(
        isRunning: isRunning ?? this.isRunning,
        port: port ?? this.port,
        ordersReceived: ordersReceived ?? this.ordersReceived,
        lastError: lastError,
      );
}

class WebhookNotifier extends StateNotifier<WebhookState> {
  final AppDatabase _db;
  final Ref _ref;
  final _server = PosWebhookServer();

  WebhookNotifier(this._db, this._ref) : super(const WebhookState());

  Future<void> toggle() async {
    if (state.isRunning) {
      await stop();
    } else {
      await start();
    }
  }

  Future<void> start({int port = 8081}) async {
    try {
      await _server.start(port, _handleOrder);
      state = state.copyWith(isRunning: _server.isRunning, port: port);
    } catch (e) {
      state = state.copyWith(lastError: e.toString());
    }
  }

  Future<void> stop() async {
    await _server.stop();
    state = state.copyWith(isRunning: false);
  }

  Future<void> _handleOrder(Map<String, dynamic> data) async {
    final channel = data['channel'] as String? ?? 'webhook';
    final customerName = data['customer_name'] as String?;
    final customerPhone = data['customer_phone'] as String?;
    final notes = data['notes'] as String?;
    final rawItems =
        (data['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    final orderType = switch (channel) {
      'car_delivery' => 'delivery',
      'takeaway' => 'takeaway',
      _ => 'dine_in',
    };

    final orderNumber = '#W${DateTime.now().millisecondsSinceEpoch % 100000}';
    final orderId = await _db.ordersDao.insertOrder(
      OrdersCompanion.insert(
        orderNumber: orderNumber,
        channel: Value(channel),
        type: Value(orderType),
        status: const Value('pending'),
        customerName: Value(customerName),
        customerPhone: Value(customerPhone),
        notes: Value(notes),
      ),
    );

    for (final item in rawItems) {
      await _db.ordersDao.insertOrderItem(
        OrderItemsCompanion.insert(
          orderId: orderId,
          name: item['name'] as String? ?? 'Item',
          unitPrice: (item['price'] as num?)?.toDouble() ?? 0.0,
          quantity: Value((item['quantity'] as num?)?.toInt() ?? 1),
          notes: Value(item['notes'] as String?),
        ),
      );
    }

    state = state.copyWith(
      ordersReceived: state.ordersReceived + 1,
      lastError: null,
    );

    final total = rawItems.fold<double>(
      0,
      (sum, item) =>
          sum +
          ((item['price'] as num?)?.toDouble() ?? 0) *
              ((item['quantity'] as num?)?.toDouble() ?? 1),
    );
    _ref.read(orderNotificationProvider.notifier).notifyLocalOrder(
          orderNumber: orderNumber,
          channel: channel,
          customerName: customerName,
          total: total,
        );
  }

  @override
  void dispose() {
    _server.stop();
    super.dispose();
  }
}

final webhookProvider =
    StateNotifierProvider<WebhookNotifier, WebhookState>((ref) {
  return WebhookNotifier(ref.watch(dbProvider), ref);
});

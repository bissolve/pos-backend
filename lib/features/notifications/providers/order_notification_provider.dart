import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/alert_sound_service.dart';
import '../services/order_socket_service.dart';

class OrderNotification {
  final String orderNumber;
  final String channel;
  final String? customerName;
  final double total;
  final DateTime receivedAt;

  const OrderNotification({
    required this.orderNumber,
    required this.channel,
    this.customerName,
    this.total = 0,
    required this.receivedAt,
  });
}

class OrderNotificationState {
  final List<OrderNotification> recent;
  final bool socketConnected;

  const OrderNotificationState({
    this.recent = const [],
    this.socketConnected = false,
  });

  OrderNotificationState copyWith({
    List<OrderNotification>? recent,
    bool? socketConnected,
  }) =>
      OrderNotificationState(
        recent: recent ?? this.recent,
        socketConnected: socketConnected ?? this.socketConnected,
      );
}

class OrderNotificationNotifier extends StateNotifier<OrderNotificationState> {
  final OrderSocketService _socketService;
  final AlertSoundService _soundService;

  OrderNotificationNotifier(this._socketService, this._soundService)
      : super(const OrderNotificationState());

  /// Connects to the backend's live order feed — call once a backend
  /// connection exists (see BackendSyncProvider). Safe to call again after
  /// reconnecting; a stale connection is replaced.
  Future<void> connect() async {
    await _socketService.connect(_handleRemoteOrder);
    state = state.copyWith(socketConnected: _socketService.isConnected);
  }

  void disconnect() {
    _socketService.disconnect();
    state = state.copyWith(socketConnected: false);
  }

  /// Entry point for orders that never touch the backend — the local
  /// device-side webhook listener (lib/features/webhook/) writes straight to
  /// the local database, so it reports its own arrivals here directly.
  void notifyLocalOrder({
    required String orderNumber,
    required String channel,
    String? customerName,
    double total = 0,
  }) {
    _pushNotification(OrderNotification(
      orderNumber: orderNumber,
      channel: channel,
      customerName: customerName,
      total: total,
      receivedAt: DateTime.now(),
    ));
  }

  void _handleRemoteOrder(Map<String, dynamic> order) {
    double total = 0;
    final items = order['items'];
    if (items is List) {
      for (final item in items) {
        if (item is Map) {
          final unitPrice = _asDouble(item['unitPrice']);
          final qty = _asDouble(item['quantity']);
          final vat = _asDouble(item['vatRate']);
          final sub = unitPrice * qty;
          total += sub + sub * vat;
        }
      }
    }
    total += _asDouble(order['deliveryFee']);

    _pushNotification(OrderNotification(
      orderNumber: order['orderNumber']?.toString() ?? '—',
      channel: order['channel']?.toString() ?? 'webhook',
      customerName: order['customerName']?.toString(),
      total: total,
      receivedAt: DateTime.now(),
    ));
  }

  /// TypeORM decimal columns (unitPrice, vatRate, deliveryFee, ...) serialize
  /// as JSON strings, not numbers — a plain `as num?` cast throws on those
  /// instead of returning null, so parse both representations here.
  double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }

  void _pushNotification(OrderNotification notification) {
    state = state.copyWith(recent: [notification, ...state.recent].take(20).toList());
    _soundService.playNewOrderChime();
  }

  void dismiss(OrderNotification notification) {
    state = state.copyWith(
      recent: state.recent.where((n) => n != notification).toList(),
    );
  }

  @override
  void dispose() {
    _socketService.disconnect();
    super.dispose();
  }
}

final _socketServiceProvider = Provider<OrderSocketService>((ref) => OrderSocketService());

final _soundServiceProvider = Provider<AlertSoundService>((ref) {
  final service = AlertSoundService();
  ref.onDispose(service.dispose);
  return service;
});

final orderNotificationProvider =
    StateNotifierProvider<OrderNotificationNotifier, OrderNotificationState>((ref) {
  return OrderNotificationNotifier(
    ref.read(_socketServiceProvider),
    ref.read(_soundServiceProvider),
  );
});

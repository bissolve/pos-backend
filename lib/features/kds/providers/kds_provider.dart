import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../features/orders/models/pos_order.dart';
import '../../talabat/providers/talabat_provider.dart';
import '../mocks/kds_mock_orders.dart';

/// Provider for tracking the selected filter channel (e.g. null for all, or a specific channel)
final kdsFilterChannelProvider = StateProvider<OrderChannel?>((ref) => null);

/// Provider tracking the active KDS orders view mode (Active vs Ready/History)
enum KdsViewMode { active, completed }
final kdsViewModeProvider = StateProvider<KdsViewMode>((ref) => KdsViewMode.active);

class KdsOrdersNotifier extends StateNotifier<List<PosOrder>> {
  final Ref _ref;

  KdsOrdersNotifier(this._ref) : super([]) {
    // Populate with mock data initially
    state = KdsMockOrders.getMockOrders();
  }

  /// Adds a new order (called by webhook handler or manual entries)
  void addOrder(PosOrder order) {
    // Avoid duplicates
    if (state.any((o) => o.id == order.id)) return;
    state = [...state, order];
  }

  /// Transition order from pending/confirmed to preparing.
  void startPreparation(String orderId, {int prepTimeMinutes = 20}) {
    state = state.map((order) {
      if (order.id == orderId) {
        return order.copyWith(
          status: OrderStatus.preparing,
          estimatedPreparationTimeMinutes: prepTimeMinutes,
          updatedAt: DateTime.now(),
        );
      }
      return order;
    }).toList();
  }

  /// Transition order to ready. If from Talabat, trigger platform sync.
  Future<void> completePreparation(String orderId) async {
    PosOrder? targetOrder;
    state = state.map((order) {
      if (order.id == orderId) {
        targetOrder = order.copyWith(
          status: OrderStatus.ready,
          updatedAt: DateTime.now(),
        );
        return targetOrder!;
      }
      return order;
    }).toList();

    // Closed-loop integration: Sync back status if it's a Talabat order
    if (targetOrder != null &&
        targetOrder!.channel == OrderChannel.talabat &&
        targetOrder!.externalOrderId != null) {
      try {
        final syncNotifier = _ref.read(talabatOrderSyncProvider.notifier);
        await syncNotifier.markTalabatOrderReady(targetOrder!.externalOrderId!);
      } catch (e) {
        // Log or handle sync error gracefully (e.g., show notification banner in a real UI)
      }
    }
  }

  /// Serve/deliver the order (removing it from active KDS grid)
  void serveOrder(String orderId) {
    state = state.map((order) {
      if (order.id == orderId) {
        return order.copyWith(
          status: OrderStatus.served,
          updatedAt: DateTime.now(),
        );
      }
      return order;
    }).toList();
  }

  /// Cancel/Reject an order. Triggers Talabat API sync if applicable.
  Future<void> cancelOrder(String orderId, String reasonCode, [String? explanation]) async {
    PosOrder? targetOrder;
    state = state.map((order) {
      if (order.id == orderId) {
        targetOrder = order.copyWith(
          status: OrderStatus.cancelled,
          cancellationReason: '$reasonCode: ${explanation ?? ""}',
          updatedAt: DateTime.now(),
        );
        return targetOrder!;
      }
      return order;
    }).toList();

    if (targetOrder != null &&
        targetOrder!.channel == OrderChannel.talabat &&
        targetOrder!.externalOrderId != null) {
      try {
        final syncNotifier = _ref.read(talabatOrderSyncProvider.notifier);
        await syncNotifier.cancelTalabatOrder(
          targetOrder!.externalOrderId!,
          reasonCode,
          explanation,
        );
      } catch (_) {}
    }
  }
}

/// Provides the active order state manager for the kitchen.
final kdsOrdersProvider = StateNotifierProvider<KdsOrdersNotifier, List<PosOrder>>((ref) {
  return KdsOrdersNotifier(ref);
});

/// Provides the filtered list of orders for display in the KDS.
final kdsFilteredOrdersProvider = Provider<List<PosOrder>>((ref) {
  final orders = ref.watch(kdsOrdersProvider);
  final activeChannel = ref.watch(kdsFilterChannelProvider);
  final viewMode = ref.watch(kdsViewModeProvider);

  return orders.where((order) {
    // 1. Filter by Channel
    if (activeChannel != null && order.channel != activeChannel) {
      return false;
    }

    // 2. Filter by View Mode
    if (viewMode == KdsViewMode.active) {
      // Active display shows Pending, Confirmed, Preparing
      return order.status == OrderStatus.pending ||
          order.status == OrderStatus.confirmed ||
          order.status == OrderStatus.preparing;
    } else {
      // Completed/Ready display shows Ready, Served, Delivered
      return order.status == OrderStatus.ready ||
          order.status == OrderStatus.served ||
          order.status == OrderStatus.delivered;
    }
  }).toList()
    // Sort: oldest orders first so kitchen prepares in order of queue placement
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
});

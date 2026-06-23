import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_system/features/orders/models/pos_order.dart';
import 'package:pos_system/features/kds/providers/kds_provider.dart';

void main() {
  group('KDS State Management & Filtering Tests', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test('Initializes state with mock orders', () {
      final orders = container.read(kdsOrdersProvider);
      
      expect(orders, isNotEmpty);
      expect(orders.length, equals(5));
      expect(orders.any((o) => o.channel == OrderChannel.talabat), isTrue);
      expect(orders.any((o) => o.channel == OrderChannel.inHouse), isTrue);
    });

    test('Filters orders by View Mode (Active vs Completed)', () {
      // By default, view mode is Active (shows pending, confirmed, preparing)
      var filtered = container.read(kdsFilteredOrdersProvider);
      expect(filtered.every((o) => o.status == OrderStatus.pending ||
                                    o.status == OrderStatus.confirmed ||
                                    o.status == OrderStatus.preparing), isTrue);

      // Change view mode to Completed (shows ready, served, delivered)
      container.read(kdsViewModeProvider.notifier).state = KdsViewMode.completed;
      filtered = container.read(kdsFilteredOrdersProvider);
      
      expect(filtered.every((o) => o.status == OrderStatus.ready ||
                                    o.status == OrderStatus.served ||
                                    o.status == OrderStatus.delivered), isTrue);
    });

    test('Filters orders by Channel', () {
      // Set filter to Talabat channel
      container.read(kdsFilterChannelProvider.notifier).state = OrderChannel.talabat;
      
      final filtered = container.read(kdsFilteredOrdersProvider);
      expect(filtered.every((o) => o.channel == OrderChannel.talabat), isTrue);
    });

    test('Verify Order Status Transitions (Start, Ready, Serve)', () async {
      final notifier = container.read(kdsOrdersProvider.notifier);
      
      // Get the in-house order with ID '1001' (which starts as pending)
      var orders = container.read(kdsOrdersProvider);
      final inHouseOrder = orders.firstWhere((o) => o.id == '1001');
      expect(inHouseOrder.status, equals(OrderStatus.pending));

      // 1. Start preparation
      notifier.startPreparation('1001', prepTimeMinutes: 25);
      orders = container.read(kdsOrdersProvider);
      var updated = orders.firstWhere((o) => o.id == '1001');
      
      expect(updated.status, equals(OrderStatus.preparing));
      expect(updated.estimatedPreparationTimeMinutes, equals(25));

      // 2. Complete preparation (Mark Ready)
      await notifier.completePreparation('1001');
      orders = container.read(kdsOrdersProvider);
      updated = orders.firstWhere((o) => o.id == '1001');
      
      expect(updated.status, equals(OrderStatus.ready));

      // 3. Serve the order
      notifier.serveOrder('1001');
      orders = container.read(kdsOrdersProvider);
      updated = orders.firstWhere((o) => o.id == '1001');
      
      expect(updated.status, equals(OrderStatus.served));
    });

    test('Add new orders prevents duplicates', () {
      final notifier = container.read(kdsOrdersProvider.notifier);
      final initialCount = container.read(kdsOrdersProvider).length;

      final newOrder = PosOrder(
        id: '1005',
        channel: OrderChannel.inHouse,
        status: OrderStatus.pending,
        items: const [],
        paymentMethod: PaymentMethod.cash,
        isPaid: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Add unique order -> succeeds
      notifier.addOrder(newOrder);
      expect(container.read(kdsOrdersProvider).length, equals(initialCount + 1));

      // Try adding duplicate ID -> ignored
      notifier.addOrder(newOrder);
      expect(container.read(kdsOrdersProvider).length, equals(initialCount + 1));
    });
  });
}

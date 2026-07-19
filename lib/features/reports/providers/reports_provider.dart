import 'package:flutter/material.dart' show DateTimeRange;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../main.dart';
import '../../../shared/widgets/date_range_filter.dart';

final dateRangeProvider = StateProvider<DateTimeRange>((ref) => todayRange());

final ordersInRangeProvider = FutureProvider<List<Order>>((ref) async {
  final db = ref.watch(dbProvider);
  final range = ref.watch(dateRangeProvider);
  return db.ordersDao.getOrdersInRange(range.start, range.end);
});

final wasteTransactionsProvider =
    FutureProvider<List<InventoryTransaction>>((ref) async {
  final db = ref.watch(dbProvider);
  final range = ref.watch(dateRangeProvider);
  return db.inventoryDao.getTransactionsInRange(range.start, range.end,
      type: 'waste');
});

class StaffPerformanceRow {
  final int staffId;
  final String name;
  final List<Order> orders;
  final double totalRevenue;

  const StaffPerformanceRow({
    required this.staffId,
    required this.name,
    required this.orders,
    required this.totalRevenue,
  });

  int get orderCount => orders.length;
}

Future<double> _orderRevenue(AppDatabase db, Order order) async {
  if (!order.isPaid) return 0;
  final items = await db.ordersDao.getOrderItems(order.id);
  double total = 0;
  for (final item in items) {
    final sub = item.unitPrice * item.quantity;
    total += sub + sub * item.vatRate;
  }
  total += order.deliveryFee - order.discountAmount;
  return total;
}

Future<List<StaffPerformanceRow>> _performanceForRole(
  AppDatabase db,
  List<Order> orders,
  String role,
  int? Function(Order) staffIdOf,
) async {
  final staff = await db.staffDao.getStaff(role: role);
  final byId = {for (final s in staff) s.id: s};

  final grouped = <int, List<Order>>{};
  for (final o in orders) {
    final id = staffIdOf(o);
    if (id == null) continue;
    grouped.putIfAbsent(id, () => []).add(o);
  }

  final rows = <StaffPerformanceRow>[];
  for (final entry in grouped.entries) {
    final member = byId[entry.key];
    if (member == null) continue;
    double revenue = 0;
    for (final o in entry.value) {
      revenue += await _orderRevenue(db, o);
    }
    rows.add(StaffPerformanceRow(
      staffId: entry.key,
      name: member.name,
      orders: entry.value,
      totalRevenue: revenue,
    ));
  }
  rows.sort((a, b) => b.orderCount.compareTo(a.orderCount));
  return rows;
}

class SalesSummary {
  final List<Order> orders;
  final List<Order> paidOrders;
  final double totalRevenue;
  final Map<String, int> byChannel;
  final Map<String, int> byStatus;

  const SalesSummary({
    required this.orders,
    required this.paidOrders,
    required this.totalRevenue,
    required this.byChannel,
    required this.byStatus,
  });
}

final salesSummaryProvider = FutureProvider<SalesSummary>((ref) async {
  final db = ref.watch(dbProvider);
  final orders = await ref.watch(ordersInRangeProvider.future);
  final paid = orders.where((o) => o.isPaid).toList();

  double revenue = 0;
  for (final o in paid) {
    revenue += await _orderRevenue(db, o);
  }

  final byChannel = <String, int>{};
  final byStatus = <String, int>{};
  for (final o in orders) {
    byChannel[o.channel] = (byChannel[o.channel] ?? 0) + 1;
    byStatus[o.status] = (byStatus[o.status] ?? 0) + 1;
  }

  return SalesSummary(
    orders: orders,
    paidOrders: paid,
    totalRevenue: revenue,
    byChannel: byChannel,
    byStatus: byStatus,
  );
});

final waiterPerformanceProvider =
    FutureProvider<List<StaffPerformanceRow>>((ref) async {
  final db = ref.watch(dbProvider);
  final orders = await ref.watch(ordersInRangeProvider.future);
  return _performanceForRole(db, orders, 'waiter', (o) => o.waiterId);
});

final deliveryPerformanceProvider =
    FutureProvider<List<StaffPerformanceRow>>((ref) async {
  final db = ref.watch(dbProvider);
  final orders = await ref.watch(ordersInRangeProvider.future);
  return _performanceForRole(
      db, orders, 'delivery_boy', (o) => o.deliveryBoyId);
});

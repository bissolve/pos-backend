import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../main.dart';

// ── Cart State ────────────────────────────────────────────────────────────────

class CartItemModifier {
  final String name;
  final double priceAdjustment;
  const CartItemModifier({required this.name, required this.priceAdjustment});
}

class CartItem {
  final int menuItemId;
  final String name;
  final double unitPrice;
  final double vatRate;
  final int quantity;
  final List<CartItemModifier> modifiers;
  final String? notes;

  const CartItem({
    required this.menuItemId,
    required this.name,
    required this.unitPrice,
    this.vatRate = 0.05,
    this.quantity = 1,
    this.modifiers = const [],
    this.notes,
  });

  double get lineTotal {
    final modTotal =
        modifiers.fold<double>(0, (s, m) => s + m.priceAdjustment);
    final base = (unitPrice + modTotal) * quantity;
    return base + base * vatRate;
  }

  CartItem copyWith({int? quantity, String? notes, bool clearNotes = false}) =>
      CartItem(
        menuItemId: menuItemId,
        name: name,
        unitPrice: unitPrice,
        vatRate: vatRate,
        quantity: quantity ?? this.quantity,
        modifiers: modifiers,
        notes: clearNotes ? null : (notes ?? this.notes),
      );
}

class CartState {
  final List<CartItem> items;
  final int? existingOrderId;
  final double discountAmount;
  final String channel;
  final int? waiterId;
  final int? deliveryBoyId;

  const CartState({
    this.items = const [],
    this.existingOrderId,
    this.discountAmount = 0,
    this.channel = 'in_house',
    this.waiterId,
    this.deliveryBoyId,
  });

  double get subtotal =>
      items.fold<double>(0, (s, i) => s + i.lineTotal);

  double get total => (subtotal - discountAmount).clamp(0, double.infinity);

  bool get isEmpty => items.isEmpty;

  CartState copyWith({
    List<CartItem>? items,
    int? existingOrderId,
    double? discountAmount,
    String? channel,
    int? waiterId,
    bool clearWaiter = false,
    int? deliveryBoyId,
    bool clearDeliveryBoy = false,
  }) =>
      CartState(
        items: items ?? this.items,
        existingOrderId: existingOrderId ?? this.existingOrderId,
        discountAmount: discountAmount ?? this.discountAmount,
        channel: channel ?? this.channel,
        waiterId: clearWaiter ? null : (waiterId ?? this.waiterId),
        deliveryBoyId:
            clearDeliveryBoy ? null : (deliveryBoyId ?? this.deliveryBoyId),
      );
}

// ── Cart Notifier ─────────────────────────────────────────────────────────────

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier() : super(const CartState());

  void addItem(CartItem item) {
    final existing = state.items.indexWhere(
      (i) => i.menuItemId == item.menuItemId && i.notes == item.notes,
    );
    if (existing >= 0) {
      final updated = List<CartItem>.from(state.items);
      updated[existing] =
          updated[existing].copyWith(quantity: updated[existing].quantity + 1);
      state = state.copyWith(items: updated);
    } else {
      state = state.copyWith(items: [...state.items, item]);
    }
  }

  void removeItem(int index) {
    final updated = List<CartItem>.from(state.items)..removeAt(index);
    state = state.copyWith(items: updated);
  }

  void updateItemNotes(int index, String? notes) {
    final updated = List<CartItem>.from(state.items);
    updated[index] = (notes == null || notes.isEmpty)
        ? updated[index].copyWith(clearNotes: true)
        : updated[index].copyWith(notes: notes);
    state = state.copyWith(items: updated);
  }

  void incrementItem(int index) {
    final updated = List<CartItem>.from(state.items);
    updated[index] =
        updated[index].copyWith(quantity: updated[index].quantity + 1);
    state = state.copyWith(items: updated);
  }

  void decrementItem(int index) {
    final updated = List<CartItem>.from(state.items);
    if (updated[index].quantity <= 1) {
      updated.removeAt(index);
    } else {
      updated[index] =
          updated[index].copyWith(quantity: updated[index].quantity - 1);
    }
    state = state.copyWith(items: updated);
  }

  void setDiscount(double amount) =>
      state = state.copyWith(discountAmount: amount);

  void setChannel(String channel) =>
      state = state.copyWith(channel: channel);

  void setWaiter(int? staffId) => state = staffId == null
      ? state.copyWith(clearWaiter: true)
      : state.copyWith(waiterId: staffId);

  void setDeliveryBoy(int? staffId) => state = staffId == null
      ? state.copyWith(clearDeliveryBoy: true)
      : state.copyWith(deliveryBoyId: staffId);

  void setExistingOrder(int orderId) =>
      state = state.copyWith(existingOrderId: orderId);

  void clear() => state = const CartState();
}

final cartProvider =
    StateNotifierProvider.autoDispose<CartNotifier, CartState>(
  (ref) => CartNotifier(),
);

// ── Orders stream ─────────────────────────────────────────────────────────────

final activeOrdersProvider = StreamProvider<List<Order>>((ref) {
  return ref.watch(dbProvider).ordersDao.watchActiveOrders();
});

final allOrdersProvider = StreamProvider<List<Order>>((ref) {
  return ref.watch(dbProvider).ordersDao.watchAllOrders();
});

// ── Dashboard stats ───────────────────────────────────────────────────────────

final todayStatsProvider = FutureProvider<(int, double)>((ref) async {
  final db = ref.watch(dbProvider);
  final count = await db.ordersDao.getTodayOrderCount();
  final revenue = await db.ordersDao.getTodayRevenue();
  return (count, revenue);
});

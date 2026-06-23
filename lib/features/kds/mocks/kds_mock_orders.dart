import '../../../features/orders/models/pos_order.dart';

class KdsMockOrders {
  static List<PosOrder> getMockOrders() {
    final now = DateTime.now();
    return [
      // 1. In-House Order: Pending
      PosOrder(
        id: '1001',
        channel: OrderChannel.inHouse,
        status: OrderStatus.pending,
        items: const [
          PosOrderItem(
            itemId: 'ITEM-BURGER-01',
            name: 'Classic Cheese Burger',
            unitPrice: 28.00,
            quantity: 2,
            modifiers: [
              PosOrderModifier(id: 'MOD-CHEESE', name: 'Extra Cheddar', price: 3.00),
            ],
            notes: 'Medium well, cut in half',
          ),
          PosOrderItem(
            itemId: 'ITEM-FRIES-01',
            name: 'French Fries',
            unitPrice: 12.00,
            quantity: 1,
          ),
        ],
        customer: const CustomerInfo(
          name: 'Table 4 (Dine-In)',
        ),
        paymentMethod: PaymentMethod.unpaid,
        isPaid: false,
        createdAt: now.subtract(const Duration(minutes: 12)),
        updatedAt: now.subtract(const Duration(minutes: 12)),
      ),

      // 2. Talabat Order: Confirmed (Needs to be started)
      PosOrder(
        id: 'TAL-987654321',
        externalOrderId: '987654321',
        channel: OrderChannel.talabat,
        status: OrderStatus.confirmed,
        items: const [
          PosOrderItem(
            itemId: 'ITEM-BURGER-02',
            name: 'Double Truffle Beef Burger',
            unitPrice: 48.00,
            quantity: 1,
            modifiers: [
              PosOrderModifier(id: 'MOD-SAUCE', name: 'Extra Truffle Mayo', price: 4.00),
            ],
            notes: 'No onions please.',
          ),
          PosOrderItem(
            itemId: 'ITEM-DRINK-02',
            name: 'Coca-Cola Zero',
            unitPrice: 5.00,
            quantity: 2,
          ),
        ],
        customer: const CustomerInfo(
          name: 'Hamdan Al Maktoum',
          phone: '+971501234567',
          deliveryAddress: 'Rolex Tower, Apt 3402, Dubai, UAE',
          deliveryNotes: 'Leave at reception desk',
        ),
        paymentMethod: PaymentMethod.platformPrepaid,
        isPaid: true,
        deliveryFee: 7.00,
        discountAmount: 5.00,
        createdAt: now.subtract(const Duration(minutes: 8)),
        updatedAt: now.subtract(const Duration(minutes: 8)),
      ),

      // 3. Zomato Order: Preparing (Active in kitchen)
      PosOrder(
        id: 'ZOM-112233',
        externalOrderId: '112233',
        channel: OrderChannel.zomato,
        status: OrderStatus.preparing,
        items: const [
          PosOrderItem(
            itemId: 'ITEM-PASTA-01',
            name: 'Penne Alfredo Chicken',
            unitPrice: 42.00,
            quantity: 1,
            modifiers: [
              PosOrderModifier(id: 'MOD-MUSHROOM', name: 'Extra Mushrooms', price: 5.00),
            ],
          ),
          PosOrderItem(
            itemId: 'ITEM-SALAD-01',
            name: 'Caesar Salad',
            unitPrice: 25.00,
            quantity: 1,
          ),
        ],
        customer: const CustomerInfo(
          name: 'Sarah Khan',
          phone: '+971529876543',
          deliveryAddress: 'Marina Heights, Apt 1205, Dubai, UAE',
        ),
        paymentMethod: PaymentMethod.platformPrepaid,
        isPaid: true,
        deliveryFee: 5.00,
        estimatedPreparationTimeMinutes: 20,
        createdAt: now.subtract(const Duration(minutes: 18)),
        updatedAt: now.subtract(const Duration(minutes: 10)),
      ),

      // 4. Deliveroo Order: Ready (Awaiting Driver)
      PosOrder(
        id: 'DEL-445566',
        externalOrderId: '445566',
        channel: OrderChannel.deliveroo,
        status: OrderStatus.ready,
        items: const [
          PosOrderItem(
            itemId: 'ITEM-PIZZA-03',
            name: 'Pepperoni Pizza 12"',
            unitPrice: 45.00,
            quantity: 1,
          ),
        ],
        customer: const CustomerInfo(
          name: 'Alex Johnson',
          phone: '+971544433221',
          deliveryAddress: 'JLT Cluster Y, Lakeshore Tower',
        ),
        paymentMethod: PaymentMethod.platformPrepaid,
        isPaid: true,
        createdAt: now.subtract(const Duration(minutes: 25)),
        updatedAt: now.subtract(const Duration(minutes: 5)),
      ),

      // 5. Phone Order: Preparing (Active in kitchen)
      PosOrder(
        id: '1002',
        channel: OrderChannel.phone,
        status: OrderStatus.preparing,
        items: const [
          PosOrderItem(
            itemId: 'ITEM-TACO-02',
            name: 'Chicken Tacos Trio',
            unitPrice: 32.00,
            quantity: 2,
            modifiers: [
              PosOrderModifier(id: 'MOD-GUAC', name: 'Extra Guacamole', price: 6.00),
            ],
            notes: 'Spicy salsa on the side',
          ),
        ],
        customer: const CustomerInfo(
          name: 'Fatima Al Suwaidi',
          phone: '+971556677889',
          deliveryAddress: 'Jumeirah 3, Villa 42, Dubai',
        ),
        paymentMethod: PaymentMethod.cash,
        isPaid: false,
        deliveryFee: 10.00,
        estimatedPreparationTimeMinutes: 15,
        createdAt: now.subtract(const Duration(minutes: 10)),
        updatedAt: now.subtract(const Duration(minutes: 10)),
      ),
    ];
  }
}

enum OrderChannel {
  inHouse,
  talabat,
  zomato,
  uberEats,
  deliveroo,
  noonFood,
  website,
  phone;

  String get displayName {
    switch (this) {
      case OrderChannel.inHouse:
        return 'In-House';
      case OrderChannel.talabat:
        return 'Talabat';
      case OrderChannel.zomato:
        return 'Zomato';
      case OrderChannel.uberEats:
        return 'Uber Eats';
      case OrderChannel.deliveroo:
        return 'Deliveroo';
      case OrderChannel.noonFood:
        return 'Noon Food';
      case OrderChannel.website:
        return 'Website';
      case OrderChannel.phone:
        return 'Phone Call';
    }
  }
}

enum OrderStatus {
  pending,
  confirmed,
  preparing,
  ready,
  served,
  delivered,
  cancelled;

  String get displayName {
    switch (this) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.confirmed:
        return 'Confirmed';
      case OrderStatus.preparing:
        return 'Preparing';
      case OrderStatus.ready:
        return 'Ready';
      case OrderStatus.served:
        return 'Served';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }
}

enum PaymentMethod {
  cash,
  card,
  applePay,
  googlePay,
  platformPrepaid,
  unpaid;

  String get displayName {
    switch (this) {
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.card:
        return 'Credit/Debit Card';
      case PaymentMethod.applePay:
        return 'Apple Pay';
      case PaymentMethod.googlePay:
        return 'Google Pay';
      case PaymentMethod.platformPrepaid:
        return 'Paid via Platform';
      case PaymentMethod.unpaid:
        return 'Unpaid';
    }
  }
}

class CustomerInfo {
  final String name;
  final String? phone;
  final String? deliveryAddress;
  final String? deliveryNotes;

  const CustomerInfo({
    required this.name,
    this.phone,
    this.deliveryAddress,
    this.deliveryNotes,
  });

  factory CustomerInfo.fromJson(Map<String, dynamic> json) {
    return CustomerInfo(
      name: json['name'] as String? ?? 'Anonymous',
      phone: json['phone'] as String?,
      deliveryAddress: json['deliveryAddress'] as String?,
      deliveryNotes: json['deliveryNotes'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      if (phone != null) 'phone': phone,
      if (deliveryAddress != null) 'deliveryAddress': deliveryAddress,
      if (deliveryNotes != null) 'deliveryNotes': deliveryNotes,
    };
  }
}

class PosOrderModifier {
  final String id;
  final String name;
  final double price; // in AED
  final int quantity;

  const PosOrderModifier({
    required this.id,
    required this.name,
    required this.price,
    this.quantity = 1,
  });

  double get total => price * quantity;

  factory PosOrderModifier.fromJson(Map<String, dynamic> json) {
    return PosOrderModifier(
      id: json['id'] as String,
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
      quantity: json['quantity'] as int? ?? 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'quantity': quantity,
    };
  }
}

class PosOrderItem {
  final String itemId;
  final String name;
  final double unitPrice; // base unit price in AED (excl. VAT)
  final int quantity;
  final double vatRate; // e.g. 0.05 for 5% VAT
  final List<PosOrderModifier> modifiers;
  final String? notes;

  const PosOrderItem({
    required this.itemId,
    required this.name,
    required this.unitPrice,
    required this.quantity,
    this.vatRate = 0.05,
    this.modifiers = const [],
    this.notes,
  });

  /// The price of a single unit including all its selected modifiers (excl. VAT).
  double get unitSubtotal {
    final modifiersSum = modifiers.fold<double>(0, (sum, mod) => sum + mod.total);
    return unitPrice + modifiersSum;
  }

  /// Total subtotal for all quantities of this item, excluding tax.
  double get subtotal => unitSubtotal * quantity;

  /// Total tax (VAT) for this item.
  double get taxAmount => subtotal * vatRate;

  /// Total price including VAT for this item.
  double get totalAmount => subtotal + taxAmount;

  factory PosOrderItem.fromJson(Map<String, dynamic> json) {
    return PosOrderItem(
      itemId: json['itemId'] as String,
      name: json['name'] as String,
      unitPrice: (json['unitPrice'] as num).toDouble(),
      quantity: json['quantity'] as int,
      vatRate: (json['vatRate'] as num? ?? 0.05).toDouble(),
      modifiers: (json['modifiers'] as List<dynamic>?)
              ?.map((e) => PosOrderModifier.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      notes: json['notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'itemId': itemId,
      'name': name,
      'unitPrice': unitPrice,
      'quantity': quantity,
      'vatRate': vatRate,
      'modifiers': modifiers.map((e) => e.toJson()).toList(),
      if (notes != null) 'notes': notes,
    };
  }
}

class PosOrder {
  final String id; // local or unified order ID
  final String? externalOrderId; // ID from external channel (e.g. Talabat's ID)
  final OrderChannel channel;
  final OrderStatus status;
  final List<PosOrderItem> items;
  final CustomerInfo? customer;
  final PaymentMethod paymentMethod;
  final bool isPaid;
  final double discountAmount; // in AED
  final double deliveryFee; // in AED
  final DateTime createdAt;
  final DateTime updatedAt;
  final int? estimatedPreparationTimeMinutes;
  final String? cancellationReason;

  const PosOrder({
    required this.id,
    this.externalOrderId,
    required this.channel,
    required this.status,
    required this.items,
    this.customer,
    required this.paymentMethod,
    required this.isPaid,
    this.discountAmount = 0.0,
    this.deliveryFee = 0.0,
    required this.createdAt,
    required this.updatedAt,
    this.estimatedPreparationTimeMinutes,
    this.cancellationReason,
  });

  /// Aggregate item subtotal before discounts and delivery fee (excl. VAT).
  double get itemsSubtotal => items.fold<double>(0, (sum, item) => sum + item.subtotal);

  /// Total VAT of items.
  double get totalTaxAmount => items.fold<double>(0, (sum, item) => sum + item.taxAmount);

  /// Grand total order amount: (Subtotal - Discount + DeliveryFee) + Tax
  double get grandTotal {
    final netSubtotal = itemsSubtotal - discountAmount;
    final totalBeforeTax = (netSubtotal > 0 ? netSubtotal : 0.0) + deliveryFee;
    return totalBeforeTax + totalTaxAmount;
  }

  PosOrder copyWith({
    String? id,
    String? externalOrderId,
    OrderChannel? channel,
    OrderStatus? status,
    List<PosOrderItem>? items,
    CustomerInfo? customer,
    PaymentMethod? paymentMethod,
    bool? isPaid,
    double? discountAmount,
    double? deliveryFee,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? estimatedPreparationTimeMinutes,
    String? cancellationReason,
  }) {
    return PosOrder(
      id: id ?? this.id,
      externalOrderId: externalOrderId ?? this.externalOrderId,
      channel: channel ?? this.channel,
      status: status ?? this.status,
      items: items ?? this.items,
      customer: customer ?? this.customer,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      isPaid: isPaid ?? this.isPaid,
      discountAmount: discountAmount ?? this.discountAmount,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      estimatedPreparationTimeMinutes: estimatedPreparationTimeMinutes ?? this.estimatedPreparationTimeMinutes,
      cancellationReason: cancellationReason ?? this.cancellationReason,
    );
  }

  factory PosOrder.fromJson(Map<String, dynamic> json) {
    return PosOrder(
      id: json['id'] as String,
      externalOrderId: json['externalOrderId'] as String?,
      channel: OrderChannel.values.byName(json['channel'] as String),
      status: OrderStatus.values.byName(json['status'] as String),
      items: (json['items'] as List<dynamic>)
          .map((e) => PosOrderItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      customer: json['customer'] != null
          ? CustomerInfo.fromJson(json['customer'] as Map<String, dynamic>)
          : null,
      paymentMethod: PaymentMethod.values.byName(json['paymentMethod'] as String),
      isPaid: json['isPaid'] as bool? ?? false,
      discountAmount: (json['discountAmount'] as num? ?? 0.0).toDouble(),
      deliveryFee: (json['deliveryFee'] as num? ?? 0.0).toDouble(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      estimatedPreparationTimeMinutes: json['estimatedPreparationTimeMinutes'] as int?,
      cancellationReason: json['cancellationReason'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (externalOrderId != null) 'externalOrderId': externalOrderId,
      'channel': channel.name,
      'status': status.name,
      'items': items.map((e) => e.toJson()).toList(),
      if (customer != null) 'customer': customer!.toJson(),
      'paymentMethod': paymentMethod.name,
      'isPaid': isPaid,
      'discountAmount': discountAmount,
      'deliveryFee': deliveryFee,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      if (estimatedPreparationTimeMinutes != null)
        'estimatedPreparationTimeMinutes': estimatedPreparationTimeMinutes,
      if (cancellationReason != null) 'cancellationReason': cancellationReason,
    };
  }
}

/// Represents the authorization response from Talabat.
class TalabatAuthToken {
  final String accessToken;
  final String tokenType;
  final int expiresIn;
  final String? scope;
  final DateTime expiresAt;

  TalabatAuthToken({
    required this.accessToken,
    required this.tokenType,
    required this.expiresIn,
    this.scope,
    DateTime? expiresAt,
  }) : expiresAt = expiresAt ?? DateTime.now().add(Duration(seconds: expiresIn));

  bool get isExpired => DateTime.now().isAfter(expiresAt.subtract(const Duration(minutes: 5)));

  factory TalabatAuthToken.fromJson(Map<String, dynamic> json) {
    return TalabatAuthToken(
      accessToken: json['access_token'] as String,
      tokenType: json['token_type'] as String? ?? 'Bearer',
      expiresIn: json['expires_in'] as int? ?? 3600,
      scope: json['scope'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'access_token': accessToken,
      'token_type': tokenType,
      'expires_in': expiresIn,
      if (scope != null) 'scope': scope,
    };
  }
}

/// Order status on Talabat / Delivery Hero platform
enum TalabatOrderStatus {
  placed,
  accepted,
  preparing,
  ready,
  dispatched,
  delivered,
  cancelled;

  String toJson() => name.toUpperCase();

  static TalabatOrderStatus fromJson(String value) {
    switch (value.toUpperCase()) {
      case 'PLACED':
        return TalabatOrderStatus.placed;
      case 'ACCEPTED':
        return TalabatOrderStatus.accepted;
      case 'PREPARING':
        return TalabatOrderStatus.preparing;
      case 'READY':
        return TalabatOrderStatus.ready;
      case 'DISPATCHED':
        return TalabatOrderStatus.dispatched;
      case 'DELIVERED':
        return TalabatOrderStatus.delivered;
      case 'CANCELLED':
        return TalabatOrderStatus.cancelled;
      default:
        return TalabatOrderStatus.placed;
    }
  }
}

class TalabatCustomer {
  final String firstName;
  final String lastName;
  final String phone;
  final String? email;

  const TalabatCustomer({
    required this.firstName,
    required this.lastName,
    required this.phone,
    this.email,
  });

  String get fullName => '$firstName $lastName'.trim();

  factory TalabatCustomer.fromJson(Map<String, dynamic> json) {
    return TalabatCustomer(
      firstName: json['first_name'] as String? ?? '',
      lastName: json['last_name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'first_name': firstName,
      'last_name': lastName,
      'phone': phone,
      if (email != null) 'email': email,
    };
  }
}

class TalabatAddress {
  final String formattedAddress;
  final String? city;
  final String? street;
  final double? latitude;
  final double? longitude;

  const TalabatAddress({
    required this.formattedAddress,
    this.city,
    this.street,
    this.latitude,
    this.longitude,
  });

  factory TalabatAddress.fromJson(Map<String, dynamic> json) {
    return TalabatAddress(
      formattedAddress: json['formatted_address'] as String? ?? '',
      city: json['city'] as String?,
      street: json['street'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'formatted_address': formattedAddress,
      if (city != null) 'city': city,
      if (street != null) 'street': street,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
    };
  }
}

class TalabatDeliveryInfo {
  final String deliveryType; // "DELIVERY_BY_MARKETPLACE" or "DELIVERY_BY_VENDOR" or "PICKUP"
  final TalabatAddress? address;
  final String? dispatchNotes;

  const TalabatDeliveryInfo({
    required this.deliveryType,
    this.address,
    this.dispatchNotes,
  });

  factory TalabatDeliveryInfo.fromJson(Map<String, dynamic> json) {
    return TalabatDeliveryInfo(
      deliveryType: json['delivery_type'] as String? ?? 'DELIVERY_BY_MARKETPLACE',
      address: json['address'] != null
          ? TalabatAddress.fromJson(json['address'] as Map<String, dynamic>)
          : null,
      dispatchNotes: json['dispatch_notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'delivery_type': deliveryType,
      if (address != null) 'address': address!.toJson(),
      if (dispatchNotes != null) 'dispatch_notes': dispatchNotes,
    };
  }
}

class TalabatPaymentInfo {
  final String type; // "ONLINE" or "CASH"
  final double subtotal; // AED
  final double deliveryFee; // AED
  final double discount; // AED
  final double vatAmount; // AED
  final double total; // AED

  const TalabatPaymentInfo({
    required this.type,
    required this.subtotal,
    required this.deliveryFee,
    required this.discount,
    required this.vatAmount,
    required this.total,
  });

  factory TalabatPaymentInfo.fromJson(Map<String, dynamic> json) {
    return TalabatPaymentInfo(
      type: json['type'] as String? ?? 'ONLINE',
      subtotal: (json['subtotal'] as num? ?? 0.0).toDouble(),
      deliveryFee: (json['delivery_fee'] as num? ?? 0.0).toDouble(),
      discount: (json['discount'] as num? ?? 0.0).toDouble(),
      vatAmount: (json['vat_amount'] as num? ?? 0.0).toDouble(),
      total: (json['total'] as num? ?? 0.0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'subtotal': subtotal,
      'delivery_fee': deliveryFee,
      'discount': discount,
      'vat_amount': vatAmount,
      'total': total,
    };
  }
}

class TalabatModifier {
  final String id;
  final String code; // Map to internal POS SKU/Modifier ID
  final String name;
  final double unitPrice;
  final int quantity;

  const TalabatModifier({
    required this.id,
    required this.code,
    required this.name,
    required this.unitPrice,
    required this.quantity,
  });

  factory TalabatModifier.fromJson(Map<String, dynamic> json) {
    return TalabatModifier(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      unitPrice: (json['unit_price'] as num? ?? 0.0).toDouble(),
      quantity: json['quantity'] as int? ?? 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'name': name,
      'unit_price': unitPrice,
      'quantity': quantity,
    };
  }
}

class TalabatItem {
  final String id;
  final String code; // Map to internal POS SKU/Item ID
  final String name;
  final int quantity;
  final double unitPrice;
  final double totalPrice;
  final String? comment;
  final List<TalabatModifier> modifiers;

  const TalabatItem({
    required this.id,
    required this.code,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    this.comment,
    this.modifiers = const [],
  });

  factory TalabatItem.fromJson(Map<String, dynamic> json) {
    return TalabatItem(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      quantity: json['quantity'] as int? ?? 1,
      unitPrice: (json['unit_price'] as num? ?? 0.0).toDouble(),
      totalPrice: (json['total_price'] as num? ?? 0.0).toDouble(),
      comment: json['comment'] as String?,
      modifiers: (json['modifiers'] as List<dynamic>?)
              ?.map((e) => TalabatModifier.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'name': name,
      'quantity': quantity,
      'unit_price': unitPrice,
      'total_price': totalPrice,
      if (comment != null) 'comment': comment,
      'modifiers': modifiers.map((e) => e.toJson()).toList(),
    };
  }
}

class TalabatOrder {
  final String orderId;
  final String vendorCode; // Restaurant ID on Talabat
  final TalabatOrderStatus status;
  final TalabatCustomer customer;
  final TalabatDeliveryInfo delivery;
  final TalabatPaymentInfo payment;
  final List<TalabatItem> items;
  final DateTime createdAt;

  const TalabatOrder({
    required this.orderId,
    required this.vendorCode,
    required this.status,
    required this.customer,
    required this.delivery,
    required this.payment,
    required this.items,
    required this.createdAt,
  });

  factory TalabatOrder.fromJson(Map<String, dynamic> json) {
    return TalabatOrder(
      orderId: json['order_id'] as String,
      vendorCode: json['vendor_code'] as String,
      status: TalabatOrderStatus.fromJson(json['status'] as String? ?? 'PLACED'),
      customer: TalabatCustomer.fromJson(json['customer'] as Map<String, dynamic>),
      delivery: TalabatDeliveryInfo.fromJson(json['delivery'] as Map<String, dynamic>),
      payment: TalabatPaymentInfo.fromJson(json['payment'] as Map<String, dynamic>),
      items: (json['items'] as List<dynamic>)
          .map((e) => TalabatItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'order_id': orderId,
      'vendor_code': vendorCode,
      'status': status.toJson(),
      'customer': customer.toJson(),
      'delivery': delivery.toJson(),
      'payment': payment.toJson(),
      'items': items.map((e) => e.toJson()).toList(),
      'created_at': createdAt.toIso8601String(),
    };
  }
}

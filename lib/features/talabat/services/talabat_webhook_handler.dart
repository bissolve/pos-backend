import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../../orders/models/pos_order.dart';
import '../models/talabat_models.dart';

/// Exception thrown when webhook verification or parsing fails.
class WebhookException implements Exception {
  final String message;
  WebhookException(this.message);

  @override
  String toString() => 'WebhookException: $message';
}

/// Handler responsible for receiving, verifying, and parsing incoming Talabat webhooks
/// and mapping them to internal POS orders.
class TalabatWebhookHandler {
  /// Verifies the webhook signature. Talabat typically sends a signature in the header
  /// (e.g., `X-Talabat-Signature` or via HMAC-SHA256) using a shared webhook secret.
  ///
  /// [payload] is the raw string body of the HTTP POST request.
  /// [signature] is the signature value received from the request headers.
  /// [secret] is the shared secret configured in the Talabat Merchant Portal.
  bool verifySignature({
    required String payload,
    required String signature,
    required String secret,
  }) {
    if (signature.isEmpty || secret.isEmpty) return false;

    try {
      final key = utf8.encode(secret);
      final bytes = utf8.encode(payload);
      final hmac = Hmac(sha256, key);
      final digest = hmac.convert(bytes);
      
      final expectedSignature = digest.toString();
      
      // Time-constant comparison to prevent timing attacks
      if (signature.length != expectedSignature.length) return false;
      
      int result = 0;
      for (int i = 0; i < signature.length; i++) {
        result |= signature.codeUnitAt(i) ^ expectedSignature.codeUnitAt(i);
      }
      return result == 0;
    } catch (_) {
      return false;
    }
  }

  /// Parses the raw JSON map received from a Talabat Webhook.
  /// Validates mandatory fields and returns a [TalabatOrder] model.
  TalabatOrder parseWebhookPayload(Map<String, dynamic> json) {
    // Basic structural validation
    if (!json.containsKey('order_id')) {
      throw WebhookException("Missing required field: 'order_id'");
    }
    if (!json.containsKey('vendor_code')) {
      throw WebhookException("Missing required field: 'vendor_code'");
    }
    if (!json.containsKey('items') || json['items'] is! List) {
      throw WebhookException("Missing or invalid field: 'items'");
    }
    if (!json.containsKey('payment') || json['payment'] is! Map) {
      throw WebhookException("Missing or invalid field: 'payment'");
    }
    if (!json.containsKey('customer') || json['customer'] is! Map) {
      throw WebhookException("Missing or invalid field: 'customer'");
    }

    try {
      return TalabatOrder.fromJson(json);
    } catch (e) {
      throw WebhookException('Failed to deserialize TalabatOrder: $e');
    }
  }

  /// Normalizes a [TalabatOrder] into the unified internal [PosOrder] structure.
  /// Applies VAT calculations, maps statuses, payment options, and formats details.
  PosOrder mapToPosOrder(TalabatOrder talabatOrder) {
    // Map payment method
    final rawPaymentType = talabatOrder.payment.type.toUpperCase();
    final PaymentMethod paymentMethod;
    final bool isPaid;

    if (rawPaymentType == 'ONLINE') {
      paymentMethod = PaymentMethod.platformPrepaid;
      isPaid = true; // prepaid on Talabat
    } else if (rawPaymentType == 'CASH') {
      paymentMethod = PaymentMethod.cash;
      isPaid = false; // Cash on delivery/collection
    } else {
      paymentMethod = PaymentMethod.card;
      isPaid = true;
    }

    // Map order status
    final OrderStatus posStatus;
    switch (talabatOrder.status) {
      case TalabatOrderStatus.placed:
        posStatus = OrderStatus.pending;
        break;
      case TalabatOrderStatus.accepted:
        posStatus = OrderStatus.confirmed;
        break;
      case TalabatOrderStatus.preparing:
        posStatus = OrderStatus.preparing;
        break;
      case TalabatOrderStatus.ready:
        posStatus = OrderStatus.ready;
        break;
      case TalabatOrderStatus.dispatched:
      case TalabatOrderStatus.delivered:
        posStatus = OrderStatus.delivered;
        break;
      case TalabatOrderStatus.cancelled:
        posStatus = OrderStatus.cancelled;
        break;
    }

    // Map customer info
    final customerInfo = CustomerInfo(
      name: talabatOrder.customer.fullName,
      phone: talabatOrder.customer.phone,
      deliveryAddress: talabatOrder.delivery.address?.formattedAddress,
      deliveryNotes: talabatOrder.delivery.dispatchNotes,
    );

    // Map items
    final posItems = talabatOrder.items.map((item) {
      // Map modifiers
      final posModifiers = item.modifiers.map((mod) {
        return PosOrderModifier(
          id: mod.id.isNotEmpty ? mod.id : mod.code,
          name: mod.name,
          price: mod.unitPrice,
          quantity: mod.quantity,
        );
      }).toList();

      // Estimate base unit price excluding VAT (Talabat displays prices including VAT by default)
      // Since default UAE VAT is 5%, basePrice = totalInclVat / (1 + vatRate)
      const double vatRate = 0.05;
      final double totalItemPriceWithVat = item.totalPrice;
      final double totalSubtotalExclVat = totalItemPriceWithVat / (1 + vatRate);
      final double unitPriceExclVat = totalSubtotalExclVat / item.quantity;

      return PosOrderItem(
        itemId: item.code.isNotEmpty ? item.code : item.id,
        name: item.name,
        unitPrice: double.parse(unitPriceExclVat.toStringAsFixed(4)),
        quantity: item.quantity,
        vatRate: vatRate,
        modifiers: posModifiers,
        notes: item.comment,
      );
    }).toList();

    return PosOrder(
      id: 'TAL-${talabatOrder.orderId}', // Create a prefixed local ID
      externalOrderId: talabatOrder.orderId,
      channel: OrderChannel.talabat,
      status: posStatus,
      items: posItems,
      customer: customerInfo,
      paymentMethod: paymentMethod,
      isPaid: isPaid,
      discountAmount: talabatOrder.payment.discount,
      deliveryFee: talabatOrder.payment.deliveryFee,
      createdAt: talabatOrder.createdAt,
      updatedAt: DateTime.now(),
    );
  }
}

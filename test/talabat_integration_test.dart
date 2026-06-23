import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:pos_system/core/network/api_client.dart';
import 'package:pos_system/features/orders/models/pos_order.dart';
import 'package:pos_system/features/talabat/models/talabat_models.dart';
import 'package:pos_system/features/talabat/services/talabat_api_service.dart';
import 'package:pos_system/features/talabat/services/talabat_webhook_handler.dart';
import 'package:pos_system/features/talabat/services/talabat_webhook_listener.dart';
import 'package:pos_system/features/talabat/mocks/talabat_mock_payloads.dart';

void main() {
  group('Talabat Webhook Handler Tests', () {
    late TalabatWebhookHandler handler;

    setUp(() {
      handler = TalabatWebhookHandler();
    });

    test('Verify Webhook Signature Success', () {
      const payload = '{"order_id":"123"}';
      const secret = 'my_super_secret_webhook_key_123';
      
      // Expected HMAC signature for the payload and secret above
      // Calculated: hmacSha256(payload, secret) ->
      // e.g. 5d5a7114dc35408a28e3b7b25a3d7d7f766e409ec8e4e9db172f3d79f041ffbd
      const signature = '5d5a7114dc35408a28e3b7b25a3d7d7f766e409ec8e4e9db172f3d79f041ffbd';

      final isValid = handler.verifySignature(
        payload: payload,
        signature: signature,
        secret: secret,
      );

      expect(isValid, isTrue);
    });

    test('Verify Webhook Signature Failure', () {
      const payload = '{"order_id":"123"}';
      const secret = 'my_super_secret_webhook_key_123';
      const invalidSignature = 'wrong_signature_value';

      final isValid = handler.verifySignature(
        payload: payload,
        signature: invalidSignature,
        secret: secret,
      );

      expect(isValid, isFalse);
    });

    test('Parse Webhook JSON Payload into TalabatOrder', () {
      final jsonMap = jsonDecode(TalabatMockPayloads.mockWebhookOrderPayload) as Map<String, dynamic>;
      
      final order = handler.parseWebhookPayload(jsonMap);

      expect(order.orderId, '987654321');
      expect(order.vendorCode, 'VND-449');
      expect(order.status, TalabatOrderStatus.placed);
      expect(order.customer.fullName, 'Hamdan Al Maktoum');
      expect(order.customer.phone, '+971501234567');
      expect(order.delivery.deliveryType, 'DELIVERY_BY_MARKETPLACE');
      expect(order.delivery.address?.city, 'Dubai');
      expect(order.payment.type, 'ONLINE');
      expect(order.payment.total, 70.35);
      expect(order.items.length, 2);
      
      // Check first item details
      final firstItem = order.items.first;
      expect(firstItem.code, 'ITEM-BURGER-01');
      expect(firstItem.quantity, 1);
      expect(firstItem.unitPrice, 50.00);
      expect(firstItem.modifiers.length, 2);
      expect(firstItem.modifiers[0].code, 'MOD-CHEESE');
      expect(firstItem.modifiers[0].unitPrice, 3.00);
    });

    test('Map TalabatOrder to Normalized PosOrder', () {
      final jsonMap = jsonDecode(TalabatMockPayloads.mockWebhookOrderPayload) as Map<String, dynamic>;
      final talabatOrder = handler.parseWebhookPayload(jsonMap);
      
      final posOrder = handler.mapToPosOrder(talabatOrder);

      // Verify general parameters
      expect(posOrder.id, 'TAL-987654321');
      expect(posOrder.externalOrderId, '987654321');
      expect(posOrder.channel, OrderChannel.talabat);
      expect(posOrder.status, OrderStatus.pending);
      expect(posOrder.paymentMethod, PaymentMethod.platformPrepaid);
      expect(posOrder.isPaid, isTrue);
      expect(posOrder.discountAmount, 5.00);
      expect(posOrder.deliveryFee, 7.00);
      
      // Verify customer mapping
      expect(posOrder.customer, isNotNull);
      expect(posOrder.customer!.name, 'Hamdan Al Maktoum');
      expect(posOrder.customer!.phone, '+971501234567');
      expect(posOrder.customer!.deliveryAddress, contains('Rolex Tower'));
      expect(posOrder.customer!.deliveryNotes, contains('reception desk'));

      // Verify item counts
      expect(posOrder.items.length, 2);

      // Item 1 verification
      final burgerItem = posOrder.items.first;
      expect(burgerItem.itemId, 'ITEM-BURGER-01');
      expect(burgerItem.quantity, 1);
      
      // Base Price VAT exclusion: 50.0 / 1.05 = 47.6190
      expect(burgerItem.unitPrice, 47.6190);
      expect(burgerItem.vatRate, 0.05);
      expect(burgerItem.modifiers.length, 2);
      
      // Modifiers mapping
      expect(burgerItem.modifiers[0].id, 'TAL-MOD-001');
      expect(burgerItem.modifiers[0].name, 'Extra Cheddar Cheese');
      expect(burgerItem.modifiers[0].price, 3.00);
      expect(burgerItem.modifiers[0].quantity, 1);
    });
  });

  group('Talabat API Service Authentication & Request Tests', () {
    late ApiClient mockApiClient;
    late TalabatApiService apiService;

    setUp(() {
      // Initialize client pointing to mock server URL
      mockApiClient = ApiClient(baseUrl: 'https://mock.talabat.api');
      apiService = TalabatApiServiceImpl(apiClient: mockApiClient);
    });

    test('Initial Service State is Unauthenticated', () {
      expect(apiService.isAuthenticated, isFalse);
    });
  });

  group('Talabat Webhook Listener Tests', () {
    late TalabatWebhookHandler handler;
    late TalabatWebhookListener listener;
    const String secret = 'webhook_secret_key';

    setUp(() {
      handler = TalabatWebhookHandler();
      listener = TalabatWebhookListener(webhookHandler: handler);
    });

    tearDown(() async {
      if (listener.isRunning) {
        await listener.stop();
      }
    });

    test('Lifecycle - Start and Stop Local HTTP Server', () async {
      expect(listener.isRunning, isFalse);
      
      // Bind to port 0 to let OS select a free port dynamically
      await listener.start(
        address: '127.0.0.1',
        port: 0,
        webhookSecret: secret,
        onOrderReceived: (_) {},
      );

      expect(listener.isRunning, isTrue);
      expect(listener.port, isNotNull);
      expect(listener.port, greaterThan(0));

      await listener.stop();
      expect(listener.isRunning, isFalse);
    });

    test('Ingest webhook - Receive valid POST request with correct HMAC signature', () async {
      PosOrder? receivedOrder;
      
      await listener.start(
        address: '127.0.0.1',
        port: 0,
        webhookSecret: secret,
        onOrderReceived: (order) {
          receivedOrder = order;
        },
      );

      final client = HttpClient();
      final uri = Uri.parse('http://127.0.0.1:${listener.port}/webhooks/talabat');
      
      final request = await client.postUrl(uri);
      request.headers.contentType = ContentType.json;
      
      // Compute signature for testing
      final payloadStr = TalabatMockPayloads.mockWebhookOrderPayload;
      final sig = handler.verifySignature(payload: payloadStr, signature: '', secret: '') 
          ? '' 
          : '915deee37e5ec024c0840b38cf4808c1a657c79374deec1ebca930fe35f49e49'; // HMAC of payload using 'webhook_secret_key'
      
      request.headers.add('X-Talabat-Signature', sig);
      request.write(payloadStr);
      
      final response = await request.close();
      expect(response.statusCode, HttpStatus.ok);
      
      final body = await response.transform(utf8.decoder).join();
      final bodyJson = jsonDecode(body) as Map<String, dynamic>;
      
      expect(bodyJson['status'], 'SUCCESS');
      expect(bodyJson['local_order_id'], 'TAL-987654321');
      expect(receivedOrder, isNotNull);
      expect(receivedOrder!.id, 'TAL-987654321');
      expect(receivedOrder!.grandTotal, closeTo(70.35, 0.01));
      
      client.close();
    });

    test('Ingest webhook - Reject requests with invalid signature', () async {
      bool orderReceived = false;
      
      await listener.start(
        address: '127.0.0.1',
        port: 0,
        webhookSecret: secret,
        onOrderReceived: (_) {
          orderReceived = true;
        },
      );

      final client = HttpClient();
      final uri = Uri.parse('http://127.0.0.1:${listener.port}/webhooks/talabat');
      
      final request = await client.postUrl(uri);
      request.headers.contentType = ContentType.json;
      request.headers.add('X-Talabat-Signature', 'invalid_signature_signature');
      request.write(TalabatMockPayloads.mockWebhookOrderPayload);
      
      final response = await request.close();
      expect(response.statusCode, HttpStatus.unauthorized);
      
      expect(orderReceived, isFalse);
      client.close();
    });
  });
}

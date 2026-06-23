import '../../orders/models/pos_order.dart';
import 'talabat_webhook_handler.dart';

/// Web stub: HTTP server is not supported on web platform.
class TalabatWebhookListener {
  // ignore: unused_field
  final TalabatWebhookHandler _webhookHandler;

  TalabatWebhookListener({required TalabatWebhookHandler webhookHandler})
      : _webhookHandler = webhookHandler;

  bool get isRunning => false;
  int? get port => null;

  Future<void> start({
    String address = '0.0.0.0',
    int port = 8080,
    required String webhookSecret,
    required void Function(PosOrder normalizedOrder) onOrderReceived,
    void Function(String orderId, String status)? onStatusUpdate,
    void Function(String errorMessage)? onVerificationFailed,
  }) async {
    // No-op on web — webhooks must be routed through a backend proxy.
  }

  Future<void> stop() async {}
}

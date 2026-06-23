import 'dart:convert';
import 'dart:io';
import 'package:logger/logger.dart';
import '../../orders/models/pos_order.dart';
import 'talabat_webhook_handler.dart';

/// A lightweight, local HTTP server listener that receives webhook payloads
/// sent by Talabat, verifies signatures, parses payloads, and updates the local POS.
class TalabatWebhookListener {
  final TalabatWebhookHandler _webhookHandler;
  final Logger _logger = Logger();
  
  HttpServer? _server;
  bool _isListening = false;

  TalabatWebhookListener({required TalabatWebhookHandler webhookHandler})
      : _webhookHandler = webhookHandler;

  /// True if the HTTP server is currently listening for incoming webhook events.
  bool get isRunning => _isListening && _server != null;

  /// The port the server is currently bound to, or null if not running.
  int? get port => _server?.port;

  /// Starts the local HTTP Server on the specified [address] and [port].
  ///
  /// [webhookSecret] is the shared secret key used for HMAC signature validation.
  /// [onOrderReceived] callback is triggered when a new validated order is mapped successfully.
  /// [onStatusUpdate] callback is triggered when a status update webhook is received.
  Future<void> start({
    String address = '0.0.0.0',
    int port = 8080,
    required String webhookSecret,
    required void Function(PosOrder normalizedOrder) onOrderReceived,
    void Function(String orderId, String status)? onStatusUpdate,
    void Function(String errorMessage)? onVerificationFailed,
  }) async {
    if (_isListening) {
      _logger.w('Talabat Webhook Listener is already running on port ${this.port}');
      return;
    }

    try {
      _server = await HttpServer.bind(address, port, shared: true);
      _isListening = true;
      _logger.i('Talabat Webhook Listener started on http://$address:$port/webhooks/talabat');

      _server!.listen(
        (HttpRequest request) => _processRequest(
          request: request,
          webhookSecret: webhookSecret,
          onOrderReceived: onOrderReceived,
          onStatusUpdate: onStatusUpdate,
          onVerificationFailed: onVerificationFailed,
        ),
        onError: (error) {
          _logger.e('Error in Talabat Webhook HTTP server: $error');
        },
        cancelOnError: false,
      );
    } catch (e) {
      _logger.e('Failed to start Talabat Webhook Listener: $e');
      _isListening = false;
      _server = null;
      rethrow;
    }
  }

  /// Stops the local HTTP Webhook Server and releases the port.
  Future<void> stop() async {
    if (!_isListening || _server == null) return;

    _isListening = false;
    await _server!.close(force: true);
    _server = null;
    _logger.i('Talabat Webhook Listener stopped.');
  }

  /// Process incoming HTTP requests.
  Future<void> _processRequest({
    required HttpRequest request,
    required String webhookSecret,
    required void Function(PosOrder normalizedOrder) onOrderReceived,
    required void Function(String orderId, String status)? onStatusUpdate,
    required void Function(String errorMessage)? onVerificationFailed,
  }) async {
    final response = request.response;
    response.headers.contentType = ContentType.json;

    // Only allow HTTP POST requests at /webhooks/talabat
    if (request.method != 'POST') {
      response.statusCode = HttpStatus.methodNotAllowed;
      response.write(jsonEncode({'error': 'Method not allowed. Use POST.'}));
      await response.close();
      return;
    }

    if (request.uri.path != '/webhooks/talabat') {
      response.statusCode = HttpStatus.notFound;
      response.write(jsonEncode({'error': 'Endpoint not found.'}));
      await response.close();
      return;
    }

    try {
      // Read request body stream
      final String body = await utf8.decoder.bind(request).join();
      
      // Extract signature header
      final signatureHeader = request.headers.value('X-Talabat-Signature') ?? '';
      
      // Verify signature to protect against unauthorized spoof requests
      final isVerified = _webhookHandler.verifySignature(
        payload: body,
        signature: signatureHeader,
        secret: webhookSecret,
      );

      if (!isVerified) {
        _logger.w('Incoming Talabat webhook request failed signature verification.');
        onVerificationFailed?.call('Invalid HMAC signature header');
        
        response.statusCode = HttpStatus.unauthorized;
        response.write(jsonEncode({
          'error': 'Unauthorized',
          'message': 'Signature verification failed.'
        }));
        await response.close();
        return;
      }

      // Parse JSON payload
      final Map<String, dynamic> payload = jsonDecode(body) as Map<String, dynamic>;
      
      // Check event type or handle directly as incoming order
      if (payload.containsKey('order_id')) {
        // Direct order webhook
        final talabatOrder = _webhookHandler.parseWebhookPayload(payload);
        final normalizedOrder = _webhookHandler.mapToPosOrder(talabatOrder);
        
        // Notify local POS consumer (KDS and database)
        onOrderReceived(normalizedOrder);
        
        // Respond to Talabat with 200 OK or 201 Created immediately
        response.statusCode = HttpStatus.ok;
        response.write(jsonEncode({
          'status': 'SUCCESS',
          'message': 'Order ingested successfully.',
          'local_order_id': normalizedOrder.id
        }));
      } else if (payload.containsKey('event') && payload['event'] == 'order_status_update') {
        // Optional status updates broadcasted from Talabat (e.g. driver assigned)
        final orderId = payload['order_id'] as String? ?? '';
        final status = payload['status'] as String? ?? '';
        
        onStatusUpdate?.call(orderId, status);
        
        response.statusCode = HttpStatus.ok;
        response.write(jsonEncode({'status': 'SUCCESS'}));
      } else {
        response.statusCode = HttpStatus.badRequest;
        response.write(jsonEncode({
          'error': 'Bad Request',
          'message': 'Unknown webhook event format.'
        }));
      }
    } catch (e) {
      _logger.e('Failed to process webhook request: $e');
      response.statusCode = HttpStatus.badRequest;
      response.write(jsonEncode({
        'error': 'Bad Request',
        'message': e.toString(),
      }));
    } finally {
      await response.close();
    }
  }
}

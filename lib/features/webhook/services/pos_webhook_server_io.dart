import 'dart:convert';
import 'dart:io';

class PosWebhookServer {
  HttpServer? _server;

  bool get isRunning => _server != null;
  int? get port => _server?.port;

  Future<void> start(
      int port, Future<void> Function(Map<String, dynamic>) onOrder) async {
    _server = await HttpServer.bind('0.0.0.0', port, shared: true);
    _server!.listen(
      (req) => _handle(req, onOrder),
      cancelOnError: false,
    );
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }

  Future<void> _handle(
      HttpRequest req,
      Future<void> Function(Map<String, dynamic>) onOrder) async {
    final res = req.response;
    res.headers.set('Access-Control-Allow-Origin', '*');
    res.headers.set('Access-Control-Allow-Headers', 'Content-Type, Authorization');
    res.headers.contentType = ContentType.json;

    if (req.method == 'OPTIONS') {
      res.headers.set('Access-Control-Allow-Methods', 'POST, GET, OPTIONS');
      res.statusCode = HttpStatus.noContent;
      await res.close();
      return;
    }

    // Health check
    if (req.method == 'GET' && req.uri.path == '/api/health') {
      res.statusCode = HttpStatus.ok;
      res.write(jsonEncode({'status': 'ok', 'service': 'POS Webhook'}));
      await res.close();
      return;
    }

    if (req.method != 'POST' || req.uri.path != '/api/orders') {
      res.statusCode =
          req.method != 'POST' ? HttpStatus.methodNotAllowed : HttpStatus.notFound;
      res.write(jsonEncode({'error': 'Use POST /api/orders'}));
      await res.close();
      return;
    }

    try {
      final body = await utf8.decoder.bind(req).join();
      final data = jsonDecode(body) as Map<String, dynamic>;
      await onOrder(data);
      res.statusCode = HttpStatus.created;
      res.write(jsonEncode({'status': 'created'}));
    } catch (e) {
      res.statusCode = HttpStatus.badRequest;
      res.write(jsonEncode({'error': e.toString()}));
    }
    await res.close();
  }
}

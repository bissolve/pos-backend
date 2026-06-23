class PosWebhookServer {
  bool get isRunning => false;
  int? get port => null;

  Future<void> start(
      int port, Future<void> Function(Map<String, dynamic>) onOrder) async {}

  Future<void> stop() async {}
}

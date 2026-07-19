import 'package:socket_io_client/socket_io_client.dart' as io;
import '../../sync/services/backend_setup_service.dart';

typedef NewOrderCallback = void Function(Map<String, dynamic> order);

/// Connects to the backend's live `/orders` WebSocket namespace
/// (orders.gateway.ts) so new orders — including ones created via the
/// Talabat/Noon webhooks — trigger an in-app alert the moment they arrive,
/// instead of waiting for the next periodic sync.
class OrderSocketService {
  io.Socket? _socket;

  bool get isConnected => _socket?.connected ?? false;

  Future<void> connect(NewOrderCallback onNewOrder) async {
    final settings = await BackendSetupService.loadSettings();
    if (settings == null) return;

    disconnect();

    final socket = io.io(
      '${settings.baseUrl}/orders',
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setExtraHeaders({'Authorization': 'Bearer ${settings.token}'})
          .disableAutoConnect()
          .build(),
    );

    socket.onConnect((_) => socket.emit('joinBranch', settings.branchId));
    socket.on('newOrder', (data) {
      if (data is Map) {
        onNewOrder(Map<String, dynamic>.from(data));
      }
    });

    socket.connect();
    _socket = socket;
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
  }
}

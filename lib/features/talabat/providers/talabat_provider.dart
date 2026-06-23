import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../features/orders/models/pos_order.dart';
import '../models/talabat_models.dart';
import '../services/talabat_api_service.dart';
import '../services/talabat_webhook_handler.dart';
import '../services/talabat_webhook_listener.dart';

/// Provider for Talabat API Base URL. Can be adjusted for sandbox/production.
final talabatBaseUrlProvider = Provider<String>((ref) {
  // Staging/Sandbox sandbox environment by default
  return 'https://sandbox.partner.deliveryhero.io';
});

/// Provides configured [ApiClient] for Talabat API.
final talabatApiClientProvider = Provider<ApiClient>((ref) {
  final baseUrl = ref.watch(talabatBaseUrlProvider);
  return ApiClient(
    baseUrl: baseUrl,
    defaultHeaders: {
      'X-Partner-System': 'MyPOS-V1',
    },
  );
});

/// Provides the [TalabatApiService] implementation.
final talabatApiServiceProvider = Provider<TalabatApiService>((ref) {
  final apiClient = ref.watch(talabatApiClientProvider);
  return TalabatApiServiceImpl(apiClient: apiClient);
});

/// Provides the [TalabatWebhookHandler] parser.
final talabatWebhookHandlerProvider = Provider<TalabatWebhookHandler>((ref) {
  return TalabatWebhookHandler();
});

/// State notifier managing the OAuth session credentials for Talabat.
class TalabatAuthNotifier extends StateNotifier<AsyncValue<TalabatAuthToken?>> {
  final TalabatApiService _apiService;

  TalabatAuthNotifier({required TalabatApiService apiService})
      : _apiService = apiService,
        super(const AsyncValue.data(null));

  /// Authenticate using credentials from settings.
  Future<void> login(String clientId, String clientSecret) async {
    state = const AsyncValue.loading();
    try {
      final token = await _apiService.authenticate(
        clientId: clientId,
        clientSecret: clientSecret,
      );
      state = AsyncValue.data(token);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Reset the credentials / logout.
  void logout() {
    state = const AsyncValue.data(null);
  }
}

/// Provides the authentication status notifier.
final talabatAuthProvider =
    StateNotifierProvider<TalabatAuthNotifier, AsyncValue<TalabatAuthToken?>>((ref) {
  final apiService = ref.watch(talabatApiServiceProvider);
  return TalabatAuthNotifier(apiService: apiService);
});

/// Manage async synchronization operations (confirm, ready, cancel orders)
/// and update local UI status accordingly.
class TalabatOrderSyncNotifier extends StateNotifier<AsyncValue<void>> {
  final TalabatApiService _apiService;

  TalabatOrderSyncNotifier({required TalabatApiService apiService})
      : _apiService = apiService,
        super(const AsyncValue.data(null));

  Future<void> confirmTalabatOrder(String orderId, int prepTime) async {
    state = const AsyncValue.loading();
    try {
      await _apiService.confirmOrder(orderId: orderId, preparationTimeMinutes: prepTime);
      state = const AsyncValue.data(null);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> markTalabatOrderReady(String orderId) async {
    state = const AsyncValue.loading();
    try {
      await _apiService.markOrderReady(orderId: orderId);
      state = const AsyncValue.data(null);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> cancelTalabatOrder(String orderId, String reason, String? explanation) async {
    state = const AsyncValue.loading();
    try {
      await _apiService.cancelOrder(orderId: orderId, reasonCode: reason, explanation: explanation);
      state = const AsyncValue.data(null);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }
}

/// Provides order synchronization operation helper.
final talabatOrderSyncProvider =
    StateNotifierProvider<TalabatOrderSyncNotifier, AsyncValue<void>>((ref) {
  final apiService = ref.watch(talabatApiServiceProvider);
  return TalabatOrderSyncNotifier(apiService: apiService);
});

/// Provides the [TalabatWebhookListener] instance.
final talabatWebhookListenerProvider = Provider<TalabatWebhookListener>((ref) {
  final handler = ref.watch(talabatWebhookHandlerProvider);
  return TalabatWebhookListener(webhookHandler: handler);
});

/// State tracking for the Webhook Server.
class WebhookServerState {
  final bool isRunning;
  final int? port;
  final String? error;

  const WebhookServerState({
    required this.isRunning,
    this.port,
    this.error,
  });

  WebhookServerState copyWith({
    bool? isRunning,
    int? port,
    String? error,
  }) {
    return WebhookServerState(
      isRunning: isRunning ?? this.isRunning,
      port: port ?? this.port,
      error: error,
    );
  }
}

/// Notifier to start, stop, and track status of the local HTTP Webhook Listener server.
class TalabatWebhookServerNotifier extends StateNotifier<WebhookServerState> {
  final TalabatWebhookListener _listener;

  TalabatWebhookServerNotifier({required TalabatWebhookListener listener})
      : _listener = listener,
        super(const WebhookServerState(isRunning: false));

  /// Start server on specified port and address with secret.
  Future<void> startServer({
    required String secret,
    int port = 8080,
    required void Function(PosOrder order) onOrderReceived,
  }) async {
    try {
      await _listener.start(
        port: port,
        webhookSecret: secret,
        onOrderReceived: onOrderReceived,
      );
      state = WebhookServerState(isRunning: true, port: port);
    } catch (e) {
      state = WebhookServerState(isRunning: false, error: e.toString());
      rethrow;
    }
  }

  /// Shut down the HTTP server.
  Future<void> stopServer() async {
    await _listener.stop();
    state = const WebhookServerState(isRunning: false);
  }
}

/// Riverpod provider for managing Webhook server execution status.
final talabatWebhookServerProvider =
    StateNotifierProvider<TalabatWebhookServerNotifier, WebhookServerState>((ref) {
  final listener = ref.watch(talabatWebhookListenerProvider);
  return TalabatWebhookServerNotifier(listener: listener);
});


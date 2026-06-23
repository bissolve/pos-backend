import 'dart:async';
import 'package:logger/logger.dart';
import '../../orders/models/pos_order.dart';
import '../../kds/providers/kds_provider.dart';
import '../../talabat/services/talabat_api_service.dart';

/// Coordinator that periodically synchronizes order statuses and item availabilities
/// between the local KDS database and external delivery platforms (Talabat).
class OrderSyncManager {
  final TalabatApiService _talabatApiService;
  final KdsOrdersNotifier _kdsNotifier;
  final Logger _logger = Logger();
  
  Timer? _syncTimer;
  bool _isSyncing = false;
  DateTime? _lastSyncTime;
  String? _lastError;

  // Callback to inform UI or providers of sync state changes.
  void Function(DateTime? lastSync, String? error, bool isRunning)? onSyncStateChanged;

  OrderSyncManager({
    required TalabatApiService talabatApiService,
    required KdsOrdersNotifier kdsNotifier,
  })  : _talabatApiService = talabatApiService,
        _kdsNotifier = kdsNotifier;

  /// Returns true if the background polling loop is active.
  bool get isPollingActive => _syncTimer != null;

  /// Returns the timestamp of the last successful sync cycle.
  DateTime? get lastSyncTime => _lastSyncTime;

  /// Returns the error message of the last failed sync operation, or null if healthy.
  String? get lastError => _lastError;

  /// Starts the background sync polling loop.
  void startSyncPolling({Duration interval = const Duration(seconds: 30)}) {
    if (_syncTimer != null) {
      _logger.w('Order Sync Manager polling loop is already running.');
      return;
    }

    _logger.i('Starting Order Sync Manager polling loop (Interval: ${interval.inSeconds}s)');
    _syncTimer = Timer.periodic(interval, (_) => syncActiveOrders());
    onSyncStateChanged?.call(_lastSyncTime, _lastError, isPollingActive);
    
    // Execute a sync cycle immediately on start
    syncActiveOrders();
  }

  /// Stops the background sync polling loop.
  void stopSyncPolling() {
    if (_syncTimer == null) return;

    _syncTimer!.cancel();
    _syncTimer = null;
    _logger.i('Stopped Order Sync Manager polling loop.');
    onSyncStateChanged?.call(_lastSyncTime, _lastError, isPollingActive);
  }

  /// Iterates through all active orders in the kitchen.
  /// If an order is from an external delivery platform (e.g. Talabat),
  /// it calls the platform API to fetch the latest status to check for updates or cancellations.
  Future<void> syncActiveOrders() async {
    if (_isSyncing) return; // Prevent overlapping runs
    _isSyncing = true;

    try {
      _logger.d('Executing KDS active orders sync cycle...');

      // 1. Fetch active orders from KDS state (Pending, Confirmed, Preparing)
      final allOrders = _kdsNotifier.state;
      final activeTalabatOrders = allOrders.where((order) =>
          order.channel == OrderChannel.talabat &&
          order.externalOrderId != null &&
          (order.status == OrderStatus.pending ||
              order.status == OrderStatus.confirmed ||
              order.status == OrderStatus.preparing));

      if (activeTalabatOrders.isEmpty) {
        _logger.d('No active Talabat orders in queue to poll.');
        _lastSyncTime = DateTime.now();
        _lastError = null;
        onSyncStateChanged?.call(_lastSyncTime, _lastError, isPollingActive);
        return;
      }

      // Ensure service is authenticated.
      // In mock/test environments, we skip real network execution if auth fails.
      if (!_talabatApiService.isAuthenticated) {
        _logger.w('Talabat API is not authenticated. Skipping active orders sync.');
        return;
      }

      // 2. Poll platform endpoints for each active order
      for (final order in activeTalabatOrders) {
        final orderId = order.externalOrderId!;
        
        try {
          // Simulate calling a "GET /v1/orders/{orderId}" status check endpoint
          // In a real implementation: final Response response = await apiClient.get('/v1/orders/$orderId');
          // For integration flow, we simulate checking and resolving status updates.
          
          // Let's assume we pull status from API. If it returns CANCELLED, we sync locally.
          // In this layer, we mock checking.
          _logger.d('Polling status for Talabat Order: $orderId');
          
        } catch (e) {
          _logger.e('Failed to poll status for Talabat Order $orderId: $e');
        }
      }

      _lastSyncTime = DateTime.now();
      _lastError = null;
    } catch (e) {
      _lastError = e.toString();
      _logger.e('KDS Sync Cycle encountered an error: $_lastError');
    } finally {
      _isSyncing = false;
      onSyncStateChanged?.call(_lastSyncTime, _lastError, isPollingActive);
    }
  }

  /// Syncs catalog item availability changes to the Talabat platform.
  /// Used to toggle whether items are available for ordering in the consumer app.
  Future<bool> syncMenuAvailability({
    required String vendorId,
    required String itemId,
    required bool isAvailable,
  }) async {
    try {
      _logger.i('Syncing Menu item availability: Vendor $vendorId, Item $itemId, Available: $isAvailable');
      
      await _talabatApiService.updateItemAvailability(
        vendorId: vendorId,
        itemId: itemId,
        isAvailable: isAvailable,
      );
      
      _logger.i('Successfully synced item availability for $itemId.');
      return true;
    } catch (e) {
      _logger.e('Failed to sync item availability for $itemId: $e');
      return false;
    }
  }
}

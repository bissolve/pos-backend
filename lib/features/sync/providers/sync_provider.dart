import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../kds/providers/kds_provider.dart';
import '../../talabat/providers/talabat_provider.dart';
import '../services/order_sync_manager.dart';

/// State representation of the background sync service.
class SyncStatusState {
  final DateTime? lastSyncTime;
  final String? lastError;
  final bool isPolling;

  const SyncStatusState({
    this.lastSyncTime,
    this.lastError,
    required this.isPolling,
  });

  bool get hasError => lastError != null;

  SyncStatusState copyWith({
    DateTime? lastSyncTime,
    String? lastError,
    bool? isPolling,
  }) {
    return SyncStatusState(
      lastSyncTime: lastSyncTime ?? this.lastSyncTime,
      lastError: lastError, // allow clearing errors by passing null
      isPolling: isPolling ?? this.isPolling,
    );
  }
}

/// Provides the singleton [OrderSyncManager] instance.
final orderSyncManagerProvider = Provider<OrderSyncManager>((ref) {
  final talabatService = ref.watch(talabatApiServiceProvider);
  final kdsNotifier = ref.watch(kdsOrdersProvider.notifier);

  final manager = OrderSyncManager(
    talabatApiService: talabatService,
    kdsNotifier: kdsNotifier,
  );

  // Auto-dispose listener setup if ref goes away.
  ref.onDispose(() {
    manager.stopSyncPolling();
  });

  return manager;
});

/// Notifier that bridges the callback changes from the [OrderSyncManager] into Riverpod state.
class SyncStatusNotifier extends StateNotifier<SyncStatusState> {
  final OrderSyncManager _manager;

  SyncStatusNotifier({required OrderSyncManager manager})
      : _manager = manager,
        super(SyncStatusState(
          isPolling: manager.isPollingActive,
          lastSyncTime: manager.lastSyncTime,
          lastError: manager.lastError,
        )) {
    // Register sync coordinator callback
    _manager.onSyncStateChanged = (lastSync, error, isRunning) {
      if (mounted) {
        state = SyncStatusState(
          lastSyncTime: lastSync,
          lastError: error,
          isPolling: isRunning,
        );
      }
    };
  }

  /// Starts the sync loop with custom interval.
  void startSync({Duration interval = const Duration(seconds: 30)}) {
    _manager.startSyncPolling(interval: interval);
  }

  /// Stops the sync loop.
  void stopSync() {
    _manager.stopSyncPolling();
  }

  /// Triggers a manual synchronization immediately.
  Future<void> triggerManualSync() async {
    await _manager.syncActiveOrders();
  }

  /// Syncs catalog item status to Talabat.
  Future<bool> syncItemAvailability({
    required String vendorId,
    required String itemId,
    required bool isAvailable,
  }) async {
    return await _manager.syncMenuAvailability(
      vendorId: vendorId,
      itemId: itemId,
      isAvailable: isAvailable,
    );
  }
}

/// Provides the reactive state status notifier for the KDS Sync loop.
final syncStatusProvider =
    StateNotifierProvider<SyncStatusNotifier, SyncStatusState>((ref) {
  final manager = ref.watch(orderSyncManagerProvider);
  return SyncStatusNotifier(manager: manager);
});

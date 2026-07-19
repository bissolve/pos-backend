import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_system/main.dart';
import '../../notifications/providers/order_notification_provider.dart';
import '../services/backend_setup_service.dart';
import '../services/sync_service.dart';

class BackendSyncState {
  final bool isConnected;
  final bool isSyncing;
  final int pendingCount;
  final DateTime? lastSyncAt;
  final String? lastError;
  final String? lastMessage;

  const BackendSyncState({
    this.isConnected = false,
    this.isSyncing = false,
    this.pendingCount = 0,
    this.lastSyncAt,
    this.lastError,
    this.lastMessage,
  });

  BackendSyncState copyWith({
    bool? isConnected,
    bool? isSyncing,
    int? pendingCount,
    DateTime? lastSyncAt,
    String? lastError,
    String? lastMessage,
  }) =>
      BackendSyncState(
        isConnected: isConnected ?? this.isConnected,
        isSyncing: isSyncing ?? this.isSyncing,
        pendingCount: pendingCount ?? this.pendingCount,
        lastSyncAt: lastSyncAt ?? this.lastSyncAt,
        lastError: lastError,
        lastMessage: lastMessage,
      );
}

class BackendSyncNotifier extends StateNotifier<BackendSyncState> {
  final Ref _ref;

  BackendSyncNotifier(this._ref) : super(const BackendSyncState()) {
    _init();
  }

  Future<void> _init() async {
    final db = _ref.read(dbProvider);
    final settings = await BackendSetupService.loadSettings();
    final pending = await db.ordersDao.getUnsyncedOrders();
    state = state.copyWith(
      isConnected: settings != null,
      pendingCount: pending.length,
      lastSyncAt: settings?.lastSyncAt,
      lastError: null,
      lastMessage: null,
    );
    // Live "new order" push (Talabat/Noon/webhook) — connects whenever a
    // backend is configured, including on app startup if already set up.
    if (settings != null) {
      unawaited(_ref.read(orderNotificationProvider.notifier).connect());
    }
  }

  Future<void> refreshPendingCount() async {
    final db = _ref.read(dbProvider);
    final pending = await db.ordersDao.getUnsyncedOrders();
    state = state.copyWith(pendingCount: pending.length);
  }

  Future<void> connect({
    required String baseUrl,
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String restaurantName,
  }) async {
    state = state.copyWith(isSyncing: true, lastError: null, lastMessage: null);
    try {
      await BackendSetupService.connect(
        baseUrl: baseUrl,
        email: email,
        password: password,
        firstName: firstName,
        lastName: lastName,
        restaurantName: restaurantName,
      );
      await _init();
      state = state.copyWith(
        isConnected: true,
        isSyncing: false,
        lastMessage: 'Connected successfully!',
      );
    } catch (e) {
      state = state.copyWith(
        isSyncing: false,
        lastError: _friendlyError(e),
      );
    }
  }

  Future<void> sync() async {
    if (!state.isConnected || state.isSyncing) return;
    state = state.copyWith(isSyncing: true, lastError: null, lastMessage: null);
    try {
      final db = _ref.read(dbProvider);
      final result = await SyncService(db).pushUnsyncedOrders();
      await _init();
      final msg = result.synced == 0 && result.skipped == 0
          ? 'Nothing to sync — all orders are up to date.'
          : 'Synced ${result.synced} order${result.synced == 1 ? '' : 's'}'
              '${result.skipped > 0 ? ' · ${result.skipped} already on server' : ''}';
      state = state.copyWith(
        isSyncing: false,
        lastSyncAt: DateTime.now(),
        lastMessage: msg,
      );
    } catch (e) {
      state = state.copyWith(
        isSyncing: false,
        lastError: _friendlyError(e),
      );
    }
  }

  Future<void> disconnect() async {
    await BackendSetupService.clearSettings();
    _ref.read(orderNotificationProvider.notifier).disconnect();
    state = const BackendSyncState();
  }

  String _friendlyError(Object e) {
    final msg = e.toString();
    if (msg.contains('Connection refused') || msg.contains('SocketException')) {
      return 'Cannot reach server. Check the URL and that the backend is running.';
    }
    if (msg.contains('401')) return 'Wrong email or password.';
    if (msg.contains('409')) return 'Email already registered. Try logging in instead.';
    return msg.replaceFirst('Exception: ', '');
  }
}

final backendSyncProvider =
    StateNotifierProvider<BackendSyncNotifier, BackendSyncState>((ref) {
  return BackendSyncNotifier(ref);
});

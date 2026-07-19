import 'package:dio/dio.dart';
import 'package:pos_system/core/database/app_database.dart';
import 'backend_setup_service.dart';

class SyncService {
  final AppDatabase _db;

  SyncService(this._db);

  Future<SyncResult> pushUnsyncedOrders() async {
    final settings = await BackendSetupService.loadSettings();
    if (settings == null) throw Exception('Backend not configured');

    final unsyncedOrders = await _db.ordersDao.getUnsyncedOrders();
    if (unsyncedOrders.isEmpty) return SyncResult(synced: 0, skipped: 0, errors: []);

    final dio = Dio(BaseOptions(
      baseUrl: '${settings.baseUrl}/api/v1',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${settings.token}',
      },
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
    ));

    final staffById = {
      for (final s in await _db.staffDao.getStaff()) s.id: s,
    };

    final orderDtos = <Map<String, dynamic>>[];
    for (final order in unsyncedOrders) {
      final items = await _db.ordersDao.getOrderItems(order.id);
      final waiterName =
          order.waiterId != null ? staffById[order.waiterId]?.name : null;
      final deliveryBoyName = order.deliveryBoyId != null
          ? staffById[order.deliveryBoyId]?.name
          : null;
      orderDtos.add({
        'localId': order.id.toString(),
        'channel': order.channel,
        'type': order.type,
        if (order.customerName != null) 'customerName': order.customerName,
        if (order.customerPhone != null) 'customerPhone': order.customerPhone,
        if (order.notes != null) 'notes': order.notes,
        'discountAmount': order.discountAmount,
        'deliveryFee': order.deliveryFee,
        if (waiterName != null) 'waiterName': waiterName,
        if (deliveryBoyName != null) 'deliveryBoyName': deliveryBoyName,
        'items': items.map((i) => {
          'name': i.name,
          'unitPrice': i.unitPrice,
          'quantity': i.quantity,
          'vatRate': i.vatRate,
          if (i.notes != null) 'notes': i.notes,
        }).toList(),
      });
    }

    final payload = {
      'deviceId': 'flutter-pos-device',
      'branchId': settings.branchId,
      'franchiseId': settings.franchiseId,
      'lastSyncAt': settings.lastSyncAt?.toIso8601String() ??
          DateTime(2020).toIso8601String(),
      'orders': orderDtos,
    };

    final res = await dio.post('/sync/push', data: payload);
    var raw = res.data;
    if (raw is Map && raw.containsKey('data') && raw['data'] is Map) {
      raw = raw['data'];
    }
    final data = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    final synced = (data['synced'] as num?)?.toInt() ?? 0;
    final skipped = (data['skipped'] as num?)?.toInt() ?? 0;
    final errors = (data['errors'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    // Mark successfully synced orders in local DB
    final errorLocalIds = (data['errors'] as List?)
            ?.map((e) => (e as Map)['localId']?.toString() ?? '')
            .toSet() ??
        {};
    for (final order in unsyncedOrders) {
      if (!errorLocalIds.contains(order.id.toString())) {
        await _db.ordersDao.markOrderSynced(order.id);
      }
    }

    await BackendSetupService.updateLastSync(DateTime.now());
    return SyncResult(synced: synced, skipped: skipped, errors: errors);
  }
}

class SyncResult {
  final int synced;
  final int skipped;
  final List<String> errors;

  const SyncResult({
    required this.synced,
    required this.skipped,
    required this.errors,
  });
}

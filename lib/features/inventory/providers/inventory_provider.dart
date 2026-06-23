import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../main.dart';

final inventoryStreamProvider = StreamProvider<List<InventoryItem>>((ref) {
  return ref.watch(dbProvider).inventoryDao.watchInventory();
});

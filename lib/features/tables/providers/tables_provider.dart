import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../main.dart';

final tablesStreamProvider = StreamProvider<List<RestaurantTable>>((ref) {
  final db = ref.watch(dbProvider);
  return db.tablesDao.watchTables();
});

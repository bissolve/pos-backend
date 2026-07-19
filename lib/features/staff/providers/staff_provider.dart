import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../main.dart';

final staffStreamProvider = StreamProvider<List<StaffMember>>((ref) {
  final db = ref.watch(dbProvider);
  return db.staffDao.watchStaff();
});

final waitersProvider = StreamProvider<List<StaffMember>>((ref) {
  final db = ref.watch(dbProvider);
  return db.staffDao.watchStaff(role: 'waiter', activeOnly: true);
});

final deliveryBoysProvider = StreamProvider<List<StaffMember>>((ref) {
  final db = ref.watch(dbProvider);
  return db.staffDao.watchStaff(role: 'delivery_boy', activeOnly: true);
});

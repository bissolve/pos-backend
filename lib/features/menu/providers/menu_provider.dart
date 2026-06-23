import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../main.dart';

final categoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(dbProvider).menuDao.watchCategories();
});

final menuItemsProvider =
    StreamProvider.family<List<MenuItem>, int?>((ref, categoryId) {
  return ref.watch(dbProvider).menuDao.watchMenuItems(categoryId: categoryId);
});

final selectedCategoryProvider = StateProvider<int?>((ref) => null);

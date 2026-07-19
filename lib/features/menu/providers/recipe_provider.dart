import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../main.dart';

final recipeForMenuItemProvider =
    StreamProvider.family<List<RecipeIngredient>, int>((ref, menuItemId) {
  return ref.watch(dbProvider).recipeDao.watchRecipe(menuItemId);
});

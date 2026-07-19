import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../main.dart';
import '../../inventory/providers/inventory_provider.dart';
import '../providers/recipe_provider.dart';

void showRecipeEditor(BuildContext context, MenuItem item) {
  showDialog(
    context: context,
    builder: (ctx) => _RecipeEditorDialog(item: item),
  );
}

class _RecipeEditorDialog extends ConsumerStatefulWidget {
  final MenuItem item;
  const _RecipeEditorDialog({required this.item});

  @override
  ConsumerState<_RecipeEditorDialog> createState() =>
      _RecipeEditorDialogState();
}

class _RecipeEditorDialogState extends ConsumerState<_RecipeEditorDialog> {
  int? _selectedInventoryItemId;
  final _qtyCtrl = TextEditingController();

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recipeAsync = ref.watch(recipeForMenuItemProvider(widget.item.id));
    final inventoryAsync = ref.watch(inventoryStreamProvider);

    return AlertDialog(
      backgroundColor: AppTheme.surface,
      title: Text('Recipe — ${widget.item.name}'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ingredients consumed per 1 unit sold',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
            const SizedBox(height: 10),
            recipeAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text('$e'),
              data: (ingredients) {
                if (ingredients.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('No ingredients yet',
                        style: TextStyle(color: Colors.white38)),
                  );
                }
                return inventoryAsync.maybeWhen(
                  data: (invItems) {
                    final byId = {for (final i in invItems) i.id: i};
                    return Column(
                      children: ingredients.map((ing) {
                        final invItem = byId[ing.inventoryItemId];
                        return Padding(
                          padding:
                              const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  invItem?.name ?? 'Unknown item',
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                              Text(
                                '${ing.quantityPerUnit} ${invItem?.unit ?? ''}',
                                style: const TextStyle(
                                    color: Colors.white54, fontSize: 12),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close,
                                    size: 16, color: AppTheme.danger),
                                onPressed: () => ref
                                    .read(dbProvider)
                                    .recipeDao
                                    .deleteIngredient(ing.id),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    );
                  },
                  orElse: () => const SizedBox(),
                );
              },
            ),
            const Divider(height: 24),
            inventoryAsync.when(
              loading: () => const SizedBox(),
              error: (e, _) => Text('$e'),
              data: (invItems) => Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<int>(
                      initialValue: _selectedInventoryItemId,
                      dropdownColor: AppTheme.surfaceVariant,
                      isExpanded: true,
                      decoration:
                          const InputDecoration(labelText: 'Ingredient'),
                      items: invItems
                          .map((i) => DropdownMenuItem(
                              value: i.id,
                              child: Text(i.name,
                                  overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (v) =>
                          setState(() => _selectedInventoryItemId = v),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _qtyCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Qty'),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle,
                        color: AppTheme.secondary),
                    onPressed: () async {
                      final qty = double.tryParse(_qtyCtrl.text);
                      if (_selectedInventoryItemId == null ||
                          qty == null ||
                          qty <= 0) {
                        return;
                      }
                      await ref.read(dbProvider).recipeDao.upsertIngredient(
                            RecipeIngredientsCompanion.insert(
                              menuItemId: widget.item.id,
                              inventoryItemId: _selectedInventoryItemId!,
                              quantityPerUnit: qty,
                            ),
                          );
                      _qtyCtrl.clear();
                      setState(() => _selectedInventoryItemId = null);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../main.dart';
import '../providers/menu_provider.dart';
import 'recipe_editor_screen.dart';

class MenuScreen extends ConsumerStatefulWidget {
  const MenuScreen({super.key});

  @override
  ConsumerState<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends ConsumerState<MenuScreen> {
  int? _selectedCatId;

  @override
  Widget build(BuildContext context) {
    final catsAsync = ref.watch(categoriesProvider);
    final itemsAsync = ref.watch(menuItemsProvider(_selectedCatId));

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Menu Management'),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Category'),
            onPressed: () => _addCategory(context),
          ),
          TextButton.icon(
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Item'),
            onPressed:
                _selectedCatId == null ? null : () => _addItem(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Row(
        children: [
          // Category rail
          Container(
            width: 180,
            color: AppTheme.surfaceVariant,
            child: catsAsync.when(
              loading: () => const SizedBox(),
              error: (e, _) => Text('$e'),
              data: (cats) => ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: cats.map((c) {
                  final sel = c.id == _selectedCatId;
                  return ListTile(
                    selected: sel,
                    selectedTileColor:
                        AppTheme.primary.withValues(alpha: 0.15),
                    leading: Text(c.emoji,
                        style: const TextStyle(fontSize: 20)),
                    title: Text(c.name,
                        style: const TextStyle(fontSize: 13)),
                    trailing: PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert,
                          size: 16, color: Colors.white38),
                      color: AppTheme.surfaceVariant,
                      onSelected: (v) async {
                        if (v == 'delete') {
                          await ref
                              .read(dbProvider)
                              .menuDao
                              .deleteCategory(c.id);
                          if (_selectedCatId == c.id) {
                            setState(() => _selectedCatId = null);
                          }
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(children: [
                            Icon(Icons.delete_outline,
                                color: Colors.red, size: 16),
                            SizedBox(width: 8),
                            Text('Delete',
                                style: TextStyle(color: Colors.red)),
                          ]),
                        ),
                      ],
                    ),
                    onTap: () => setState(() => _selectedCatId = c.id),
                  );
                }).toList(),
              ),
            ),
          ),

          // Items grid
          Expanded(
            child: _selectedCatId == null
                ? const Center(
                    child: Text('Select a category',
                        style: TextStyle(color: Colors.white38)))
                : itemsAsync.when(
                    loading: () => const Center(
                        child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text('$e')),
                    data: (items) => items.isEmpty
                        ? const Center(
                            child: Text('No items — click Add Item',
                                style:
                                    TextStyle(color: Colors.white38)))
                        : GridView.builder(
                            padding: const EdgeInsets.all(16),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 1.2,
                            ),
                            itemCount: items.length,
                            itemBuilder: (ctx, i) =>
                                _MenuItemTile(item: items[i]),
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  void _addCategory(BuildContext context) {
    final nameCtrl = TextEditingController();
    final emojiCtrl = TextEditingController(text: '🍽️');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('New Category'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Name')),
          const SizedBox(height: 10),
          TextField(
              controller: emojiCtrl,
              decoration: const InputDecoration(labelText: 'Emoji')),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.isEmpty) return;
              await ref.read(dbProvider).menuDao.insertCategory(
                  CategoriesCompanion.insert(
                      name: nameCtrl.text,
                      emoji: Value(emojiCtrl.text)));
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _addItem(BuildContext context) {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('New Menu Item'),
        content: SizedBox(
          width: 360,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Name')),
            const SizedBox(height: 10),
            TextField(
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Price (AED excl. VAT)')),
            const SizedBox(height: 10),
            TextField(
                controller: descCtrl,
                decoration:
                    const InputDecoration(labelText: 'Description (optional)')),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final price = double.tryParse(priceCtrl.text);
              if (nameCtrl.text.isEmpty || price == null) return;
              await ref.read(dbProvider).menuDao.insertMenuItem(
                    MenuItemsCompanion.insert(
                      categoryId: _selectedCatId!,
                      name: nameCtrl.text,
                      price: price,
                      description: Value(
                          descCtrl.text.isEmpty ? null : descCtrl.text),
                    ),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class _MenuItemTile extends ConsumerWidget {
  final MenuItem item;
  const _MenuItemTile({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.read(dbProvider);
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: item.isAvailable
              ? Colors.white.withValues(alpha: 0.06)
              : AppTheme.danger.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(item.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13)),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert,
                    size: 16, color: Colors.white38),
                color: AppTheme.surfaceVariant,
                onSelected: (v) async {
                  if (v == 'toggle') {
                    await db.menuDao
                        .toggleAvailability(item.id, !item.isAvailable);
                  } else if (v == 'delete') {
                    await db.menuDao.deleteMenuItem(item.id);
                  } else if (v == 'recipe') {
                    showRecipeEditor(context, item);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'recipe',
                    child: Row(children: [
                      Icon(Icons.receipt_long_outlined,
                          color: AppTheme.secondary, size: 16),
                      SizedBox(width: 8),
                      Text('Recipe'),
                    ]),
                  ),
                  PopupMenuItem(
                    value: 'toggle',
                    child: Text(item.isAvailable
                        ? 'Mark Unavailable'
                        : 'Mark Available'),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete',
                        style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            ],
          ),
          if (item.description != null && item.description!.isNotEmpty)
            Text(
              item.description!,
              style: const TextStyle(color: Colors.white38, fontSize: 11),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'AED ${item.price.toStringAsFixed(2)}',
                style: const TextStyle(
                    color: AppTheme.secondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: item.isAvailable
                      ? AppTheme.secondary.withValues(alpha: 0.15)
                      : AppTheme.danger.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  item.isAvailable ? 'Available' : 'Unavailable',
                  style: TextStyle(
                    color: item.isAvailable
                        ? AppTheme.secondary
                        : AppTheme.danger,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

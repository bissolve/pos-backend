import 'package:drift/drift.dart';
import 'app_database.dart';

class SeedData {
  static Future<void> populate(AppDatabase db) async {
    final cats = await db.menuDao.getCategories();
    if (cats.isNotEmpty) return; // already seeded

    // ── Categories ──────────────────────────────
    final catIds = <String, int>{};
    for (final c in _categories) {
      catIds[c['name']!] = await db.menuDao.insertCategory(
        CategoriesCompanion.insert(
          name: c['name']!,
          emoji: Value(c['emoji']!),
          sortOrder: Value(int.parse(c['sort']!)),
        ),
      );
    }

    // ── Menu Items ───────────────────────────────
    for (final item in _menuItems) {
      final catId = catIds[item['category']]!;
      await db.menuDao.insertMenuItem(
        MenuItemsCompanion.insert(
          categoryId: catId,
          name: item['name']!,
          description: Value(item['desc']),
          price: double.parse(item['price']!),
          prepTimeMinutes: Value(int.parse(item['prep'] ?? '15')),
        ),
      );
    }

    // ── Tables ───────────────────────────────────
    final zones = [
      ('Main Hall', 10, 4),
      ('Terrace', 6, 2),
      ('VIP', 4, 6),
    ];
    int tableNum = 1;
    for (final (zone, count, cap) in zones) {
      for (int i = 0; i < count; i++) {
        await db.tablesDao.insertTable(
          RestaurantTablesCompanion.insert(
            tableNumber: tableNum++,
            zone: Value(zone),
            capacity: Value(cap),
          ),
        );
      }
    }

    // ── Inventory ────────────────────────────────
    for (final inv in _inventoryItems) {
      final id = await db.inventoryDao.insertItem(
        InventoryItemsCompanion.insert(
          name: inv['name']!,
          unit: Value(inv['unit']!),
          lowStockThreshold: Value(double.parse(inv['threshold']!)),
          unitCost: Value(double.parse(inv['cost']!)),
          category: Value(inv['category']!),
        ),
      );
      // set initial stock
      await db.inventoryDao.adjustStock(
        id,
        double.parse(inv['stock']!),
        'in',
        notes: 'Initial stock',
      );
    }
  }

  static const _categories = [
    {'name': 'Appetizers', 'emoji': '🥗', 'sort': '1'},
    {'name': 'Soups', 'emoji': '🍲', 'sort': '2'},
    {'name': 'Mains', 'emoji': '🍽️', 'sort': '3'},
    {'name': 'Grills', 'emoji': '🥩', 'sort': '4'},
    {'name': 'Pasta & Rice', 'emoji': '🍝', 'sort': '5'},
    {'name': 'Beverages', 'emoji': '🥤', 'sort': '6'},
    {'name': 'Desserts', 'emoji': '🍰', 'sort': '7'},
  ];

  static const _menuItems = [
    // Appetizers
    {'category': 'Appetizers', 'name': 'Hummus', 'desc': 'Classic creamy hummus with olive oil', 'price': '22', 'prep': '5'},
    {'category': 'Appetizers', 'name': 'Mixed Fattoush', 'desc': 'Fresh salad with crispy pita croutons', 'price': '28', 'prep': '8'},
    {'category': 'Appetizers', 'name': 'Falafel Plate', 'desc': 'Crispy falafel with tahini sauce', 'price': '32', 'prep': '10'},
    {'category': 'Appetizers', 'name': 'Stuffed Grape Leaves', 'desc': 'Rice and herb filled grape leaves', 'price': '35', 'prep': '5'},
    // Soups
    {'category': 'Soups', 'name': 'Lentil Soup', 'desc': 'Traditional red lentil soup', 'price': '25', 'prep': '5'},
    {'category': 'Soups', 'name': 'Chicken Broth', 'desc': 'Clear chicken soup with vermicelli', 'price': '30', 'prep': '5'},
    // Mains
    {'category': 'Mains', 'name': 'Chicken Shawarma', 'desc': 'Marinated chicken in pita with garlic sauce', 'price': '45', 'prep': '15'},
    {'category': 'Mains', 'name': 'Lamb Kebab', 'desc': 'Seasoned ground lamb on skewers', 'price': '65', 'prep': '20'},
    {'category': 'Mains', 'name': 'Grilled Sea Bass', 'desc': 'Whole grilled sea bass with herbs', 'price': '95', 'prep': '25'},
    {'category': 'Mains', 'name': 'Mixed Grill Platter', 'desc': 'Selection of grilled meats', 'price': '120', 'prep': '25'},
    // Grills
    {'category': 'Grills', 'name': 'Ribeye Steak 300g', 'desc': 'Grilled ribeye, choice of sauce', 'price': '145', 'prep': '20'},
    {'category': 'Grills', 'name': 'Chicken Breast', 'desc': 'Herb-marinated grilled chicken', 'price': '75', 'prep': '18'},
    {'category': 'Grills', 'name': 'Lamb Chops', 'desc': 'Grilled lamb chops with mint jus', 'price': '130', 'prep': '22'},
    // Pasta & Rice
    {'category': 'Pasta & Rice', 'name': 'Chicken Mandi', 'desc': 'Slow-cooked chicken with fragrant rice', 'price': '85', 'prep': '20'},
    {'category': 'Pasta & Rice', 'name': 'Lamb Biryani', 'desc': 'Aromatic basmati with tender lamb', 'price': '90', 'prep': '20'},
    {'category': 'Pasta & Rice', 'name': 'Penne Arrabbiata', 'desc': 'Penne with spicy tomato sauce', 'price': '55', 'prep': '15'},
    // Beverages
    {'category': 'Beverages', 'name': 'Fresh Orange Juice', 'desc': 'Freshly squeezed', 'price': '22', 'prep': '5'},
    {'category': 'Beverages', 'name': 'Lemon Mint', 'desc': 'Fresh lemon with mint', 'price': '20', 'prep': '5'},
    {'category': 'Beverages', 'name': 'Arabic Coffee', 'desc': 'Traditional cardamom coffee', 'price': '18', 'prep': '5'},
    {'category': 'Beverages', 'name': 'Mineral Water 500ml', 'desc': '', 'price': '8', 'prep': '1'},
    {'category': 'Beverages', 'name': 'Soft Drink', 'desc': 'Pepsi / 7UP / Miranda', 'price': '12', 'prep': '1'},
    // Desserts
    {'category': 'Desserts', 'name': 'Umm Ali', 'desc': 'Traditional Egyptian bread pudding', 'price': '35', 'prep': '10'},
    {'category': 'Desserts', 'name': 'Baklava', 'desc': 'Crispy layers with nuts and honey syrup', 'price': '30', 'prep': '5'},
    {'category': 'Desserts', 'name': 'Kunafa', 'desc': 'Warm cheese pastry with sugar syrup', 'price': '38', 'prep': '8'},
    {'category': 'Desserts', 'name': 'Chocolate Lava Cake', 'desc': 'Warm with vanilla ice cream', 'price': '45', 'prep': '12'},
  ];

  static const _inventoryItems = [
    {'name': 'Chicken Breast', 'unit': 'kg', 'stock': '25', 'threshold': '5', 'cost': '28', 'category': 'Meat & Poultry'},
    {'name': 'Lamb Shoulder', 'unit': 'kg', 'stock': '15', 'threshold': '3', 'cost': '75', 'category': 'Meat & Poultry'},
    {'name': 'Ribeye Steak', 'unit': 'kg', 'stock': '10', 'threshold': '2', 'cost': '120', 'category': 'Meat & Poultry'},
    {'name': 'Sea Bass', 'unit': 'kg', 'stock': '8', 'threshold': '2', 'cost': '85', 'category': 'Seafood'},
    {'name': 'Basmati Rice', 'unit': 'kg', 'stock': '50', 'threshold': '10', 'cost': '8', 'category': 'Dry Goods'},
    {'name': 'Penne Pasta', 'unit': 'kg', 'stock': '20', 'threshold': '5', 'cost': '6', 'category': 'Dry Goods'},
    {'name': 'Olive Oil', 'unit': 'L', 'stock': '12', 'threshold': '3', 'cost': '45', 'category': 'Condiments'},
    {'name': 'Tomatoes', 'unit': 'kg', 'stock': '20', 'threshold': '5', 'cost': '5', 'category': 'Vegetables'},
    {'name': 'Onions', 'unit': 'kg', 'stock': '15', 'threshold': '4', 'cost': '3', 'category': 'Vegetables'},
    {'name': 'Garlic', 'unit': 'kg', 'stock': '5', 'threshold': '1', 'cost': '12', 'category': 'Vegetables'},
    {'name': 'Fresh Lemons', 'unit': 'kg', 'stock': '8', 'threshold': '2', 'cost': '8', 'category': 'Fruits'},
    {'name': 'Fresh Mint', 'unit': 'bunch', 'stock': '20', 'threshold': '5', 'cost': '3', 'category': 'Herbs'},
    {'name': 'Mineral Water 500ml', 'unit': 'case', 'stock': '30', 'threshold': '5', 'cost': '30', 'category': 'Beverages'},
    {'name': 'Soft Drinks (cans)', 'unit': 'case', 'stock': '15', 'threshold': '3', 'cost': '60', 'category': 'Beverages'},
    {'name': 'Flour', 'unit': 'kg', 'stock': '40', 'threshold': '10', 'cost': '4', 'category': 'Dry Goods'},
    {'name': 'Sugar', 'unit': 'kg', 'stock': '20', 'threshold': '5', 'cost': '4', 'category': 'Dry Goods'},
    {'name': 'Tahini', 'unit': 'kg', 'stock': '6', 'threshold': '2', 'cost': '25', 'category': 'Condiments'},
    {'name': 'Pita Bread', 'unit': 'pcs', 'stock': '200', 'threshold': '50', 'cost': '0.5', 'category': 'Bread'},
  ];
}

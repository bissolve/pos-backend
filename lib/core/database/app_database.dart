import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

// ─────────────────────────────────────────────
// TABLE DEFINITIONS
// ─────────────────────────────────────────────

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get nameAr => text().nullable()();
  TextColumn get emoji => text().withDefault(const Constant('🍽️'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

class MenuItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId => integer().references(Categories, #id)();
  TextColumn get name => text().withLength(min: 1, max: 200)();
  TextColumn get nameAr => text().nullable()();
  TextColumn get description => text().nullable()();
  RealColumn get price => real()();
  RealColumn get vatRate => real().withDefault(const Constant(0.05))();
  BoolColumn get isAvailable => boolean().withDefault(const Constant(true))();
  IntColumn get prepTimeMinutes => integer().withDefault(const Constant(15))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

class ModifierGroups extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get menuItemId => integer().references(MenuItems, #id)();
  TextColumn get name => text()();
  BoolColumn get isRequired => boolean().withDefault(const Constant(false))();
  BoolColumn get isMultiSelect => boolean().withDefault(const Constant(true))();
}

class ModifierOptions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get groupId => integer().references(ModifierGroups, #id)();
  TextColumn get name => text()();
  RealColumn get priceAdjustment => real().withDefault(const Constant(0.0))();
}

class RestaurantTables extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get tableNumber => integer()();
  TextColumn get zone => text().withDefault(const Constant('Main Hall'))();
  IntColumn get capacity => integer().withDefault(const Constant(4))();
  // available | occupied | reserved | cleaning
  TextColumn get status => text().withDefault(const Constant('available'))();
  IntColumn get currentOrderId => integer().nullable()();
}

class Orders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get orderNumber => text()();
  // in_house | talabat | zomato | uber_eats | deliveroo | noon_food | phone
  TextColumn get channel => text().withDefault(const Constant('in_house'))();
  // dine_in | takeaway | delivery
  TextColumn get type => text().withDefault(const Constant('dine_in'))();
  // pending | confirmed | preparing | ready | completed | cancelled
  TextColumn get status => text().withDefault(const Constant('pending'))();
  IntColumn get tableId => integer().nullable()();
  TextColumn get customerName => text().nullable()();
  TextColumn get customerPhone => text().nullable()();
  TextColumn get notes => text().nullable()();
  // cash | card | apple_pay | google_pay | platform_prepaid
  TextColumn get paymentMethod => text().nullable()();
  BoolColumn get isPaid => boolean().withDefault(const Constant(false))();
  RealColumn get discountAmount => real().withDefault(const Constant(0.0))();
  RealColumn get deliveryFee => real().withDefault(const Constant(0.0))();
  TextColumn get externalOrderId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get syncedAt => dateTime().nullable()();
  IntColumn get waiterId => integer().nullable().references(Staff, #id)();
  IntColumn get deliveryBoyId => integer().nullable().references(Staff, #id)();
}

class OrderItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orderId => integer().references(Orders, #id)();
  IntColumn get menuItemId => integer().nullable()();
  TextColumn get name => text()();
  RealColumn get unitPrice => real()();
  IntColumn get quantity => integer().withDefault(const Constant(1))();
  RealColumn get vatRate => real().withDefault(const Constant(0.05))();
  TextColumn get notes => text().nullable()();
}

class OrderItemModifiers extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orderItemId => integer().references(OrderItems, #id)();
  TextColumn get name => text()();
  RealColumn get priceAdjustment => real().withDefault(const Constant(0.0))();
}

class InventoryItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get unit => text().withDefault(const Constant('pcs'))();
  RealColumn get currentStock => real().withDefault(const Constant(0.0))();
  RealColumn get lowStockThreshold => real().withDefault(const Constant(5.0))();
  RealColumn get unitCost => real().withDefault(const Constant(0.0))();
  TextColumn get category => text().withDefault(const Constant('General'))();
}

class InventoryTransactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get itemId => integer().references(InventoryItems, #id)();
  // in | out | adjustment | waste
  TextColumn get type => text()();
  RealColumn get quantity => real()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('StaffMember')
class Staff extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get phone => text().nullable()();
  // waiter | delivery_boy
  TextColumn get role => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class RecipeIngredients extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get menuItemId => integer().references(MenuItems, #id)();
  IntColumn get inventoryItemId => integer().references(InventoryItems, #id)();
  // inventory units consumed per 1 unit of menu item sold
  RealColumn get quantityPerUnit => real()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {menuItemId, inventoryItemId}
      ];
}

// ─────────────────────────────────────────────
// DATA ACCESS OBJECTS
// ─────────────────────────────────────────────

@DriftAccessor(tables: [Categories, MenuItems, ModifierGroups, ModifierOptions])
class MenuDao extends DatabaseAccessor<AppDatabase> with _$MenuDaoMixin {
  MenuDao(AppDatabase db) : super(db);

  Stream<List<Category>> watchCategories() => (select(categories)
        ..where((t) => t.isActive.equals(true))
        ..orderBy([(t) => OrderingTerm(expression: t.sortOrder)]))
      .watch();

  Future<List<Category>> getCategories() =>
      (select(categories)..where((t) => t.isActive.equals(true))).get();

  Future<int> insertCategory(CategoriesCompanion c) => into(categories).insert(c);
  Future<bool> updateCategory(CategoriesCompanion c) => update(categories).replace(c);
  Future<int> deleteCategory(int id) =>
      (delete(categories)..where((t) => t.id.equals(id))).go();

  Stream<List<MenuItem>> watchMenuItems({int? categoryId}) {
    return (select(menuItems)
          ..where((t) {
            if (categoryId != null) return t.categoryId.equals(categoryId);
            return const Constant(true);
          })
          ..orderBy([(t) => OrderingTerm(expression: t.sortOrder)]))
        .watch();
  }

  Future<List<MenuItem>> getMenuItems({int? categoryId}) =>
      (select(menuItems)
            ..where((t) {
              if (categoryId != null) return t.categoryId.equals(categoryId);
              return const Constant(true);
            }))
          .get();

  Future<MenuItem?> getMenuItemById(int id) =>
      (select(menuItems)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<int> insertMenuItem(MenuItemsCompanion item) => into(menuItems).insert(item);
  Future<bool> updateMenuItem(MenuItemsCompanion item) => update(menuItems).replace(item);
  Future<int> deleteMenuItem(int id) =>
      (delete(menuItems)..where((t) => t.id.equals(id))).go();

  Future<void> toggleAvailability(int id, bool available) =>
      (update(menuItems)..where((t) => t.id.equals(id)))
          .write(MenuItemsCompanion(isAvailable: Value(available)));

  Future<List<ModifierGroup>> getModifierGroups(int menuItemId) =>
      (select(modifierGroups)..where((t) => t.menuItemId.equals(menuItemId))).get();

  Future<List<ModifierOption>> getModifierOptions(int groupId) =>
      (select(modifierOptions)..where((t) => t.groupId.equals(groupId))).get();

  Future<int> insertModifierGroup(ModifierGroupsCompanion g) =>
      into(modifierGroups).insert(g);
  Future<int> insertModifierOption(ModifierOptionsCompanion o) =>
      into(modifierOptions).insert(o);
  Future<int> deleteModifierGroup(int id) =>
      (delete(modifierGroups)..where((t) => t.id.equals(id))).go();
}

@DriftAccessor(tables: [RestaurantTables, Orders])
class TablesDao extends DatabaseAccessor<AppDatabase> with _$TablesDaoMixin {
  TablesDao(AppDatabase db) : super(db);

  Stream<List<RestaurantTable>> watchTables() =>
      (select(restaurantTables)
            ..orderBy([(t) => OrderingTerm(expression: t.tableNumber)]))
          .watch();

  Future<RestaurantTable?> getTableById(int id) =>
      (select(restaurantTables)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<int> insertTable(RestaurantTablesCompanion t) =>
      into(restaurantTables).insert(t);
  Future<bool> updateTable(RestaurantTablesCompanion t) =>
      update(restaurantTables).replace(t);
  Future<int> deleteTable(int id) =>
      (delete(restaurantTables)..where((t) => t.id.equals(id))).go();

  Future<void> setTableStatus(int tableId, String status, {int? orderId}) =>
      (update(restaurantTables)..where((t) => t.id.equals(tableId))).write(
        RestaurantTablesCompanion(
          status: Value(status),
          currentOrderId: Value(orderId),
        ),
      );
}

@DriftAccessor(tables: [Orders, OrderItems, OrderItemModifiers])
class OrdersDao extends DatabaseAccessor<AppDatabase> with _$OrdersDaoMixin {
  OrdersDao(AppDatabase db) : super(db);

  Stream<List<Order>> watchActiveOrders() => (select(orders)
        ..where((t) =>
            t.status.isIn(['pending', 'confirmed', 'preparing', 'ready']))
        ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
      .watch();

  Stream<List<Order>> watchAllOrders() => (select(orders)
        ..orderBy(
            [(t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc)]))
      .watch();

  Future<Order?> getOrderById(int id) =>
      (select(orders)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<Order?> getActiveOrderForTable(int tableId) =>
      (select(orders)
            ..where((t) =>
                t.tableId.equals(tableId) &
                t.isPaid.equals(false) &
                t.status.isNotIn(['cancelled', 'completed']))
            ..limit(1))
          .getSingleOrNull();

  Future<int> insertOrder(OrdersCompanion o) => into(orders).insert(o);
  Future<bool> updateOrder(OrdersCompanion o) => update(orders).replace(o);

  Future<void> updateOrderStatus(int orderId, String status) =>
      (update(orders)..where((t) => t.id.equals(orderId))).write(
        OrdersCompanion(
          status: Value(status),
          updatedAt: Value(DateTime.now()),
        ),
      );

  Future<void> markOrderPaid(int orderId, String paymentMethod) async {
    await transaction(() async {
      final existing = await getOrderById(orderId);
      final alreadyPaid = existing?.isPaid ?? false;

      await (update(orders)..where((t) => t.id.equals(orderId))).write(
        OrdersCompanion(
          isPaid: const Value(true),
          paymentMethod: Value(paymentMethod),
          status: const Value('completed'),
          updatedAt: Value(DateTime.now()),
        ),
      );

      if (!alreadyPaid) {
        await _deductRecipeStock(orderId);
      }
    });
  }

  // Deducts recipe ingredient quantities from inventory for every item on
  // this order. Called once per order (guarded by markOrderPaid's
  // alreadyPaid check) to avoid double-deducting on repeat "mark paid" taps.
  Future<void> _deductRecipeStock(int orderId) async {
    final items = await getOrderItems(orderId);
    for (final item in items) {
      final menuItemId = item.menuItemId;
      if (menuItemId == null) continue;
      final ingredients = await attachedDatabase.recipeDao.getRecipe(menuItemId);
      for (final ing in ingredients) {
        await attachedDatabase.inventoryDao.adjustStock(
          ing.inventoryItemId,
          -(ing.quantityPerUnit * item.quantity),
          'out',
          notes: 'Auto-deducted: Order #$orderId',
        );
      }
    }
  }

  Future<List<Order>> getOrdersInRange(DateTime start, DateTime end) =>
      (select(orders)
            ..where((t) => t.createdAt.isBetweenValues(start, end))
            ..orderBy([
              (t) => OrderingTerm(
                  expression: t.createdAt, mode: OrderingMode.desc)
            ]))
          .get();

  Future<List<OrderItem>> getOrderItems(int orderId) =>
      (select(orderItems)..where((t) => t.orderId.equals(orderId))).get();

  Stream<List<OrderItem>> watchOrderItems(int orderId) =>
      (select(orderItems)..where((t) => t.orderId.equals(orderId))).watch();

  Future<int> insertOrderItem(OrderItemsCompanion item) =>
      into(orderItems).insert(item);
  Future<bool> updateOrderItem(OrderItemsCompanion item) =>
      update(orderItems).replace(item);
  Future<int> deleteOrderItem(int id) =>
      (delete(orderItems)..where((t) => t.id.equals(id))).go();

  Future<List<OrderItemModifier>> getItemModifiers(int orderItemId) =>
      (select(orderItemModifiers)
            ..where((t) => t.orderItemId.equals(orderItemId)))
          .get();

  Future<int> insertItemModifier(OrderItemModifiersCompanion mod) =>
      into(orderItemModifiers).insert(mod);

  Future<void> deleteItemModifiers(int orderItemId) =>
      (delete(orderItemModifiers)
            ..where((t) => t.orderItemId.equals(orderItemId)))
          .go();

  Future<List<Order>> getUnsyncedOrders() =>
      (select(orders)..where((t) => t.syncedAt.isNull())).get();

  Future<void> markOrderSynced(int orderId) =>
      (update(orders)..where((t) => t.id.equals(orderId))).write(
        OrdersCompanion(syncedAt: Value(DateTime.now())),
      );

  Future<int> getTodayOrderCount() async {
    final start = DateTime(
        DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final rows = await (select(orders)
          ..where((t) => t.createdAt.isBiggerOrEqualValue(start)))
        .get();
    return rows.length;
  }

  Future<double> getTodayRevenue() async {
    final start = DateTime(
        DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final paid = await (select(orders)
          ..where((t) =>
              t.isPaid.equals(true) & t.createdAt.isBiggerOrEqualValue(start)))
        .get();
    double total = 0;
    for (final order in paid) {
      final items = await getOrderItems(order.id);
      for (final item in items) {
        final sub = item.unitPrice * item.quantity;
        total += sub + sub * item.vatRate;
      }
      total += order.deliveryFee - order.discountAmount;
    }
    return total;
  }
}

@DriftAccessor(tables: [InventoryItems, InventoryTransactions])
class InventoryDao extends DatabaseAccessor<AppDatabase>
    with _$InventoryDaoMixin {
  InventoryDao(AppDatabase db) : super(db);

  Stream<List<InventoryItem>> watchInventory() =>
      (select(inventoryItems)
            ..orderBy([(t) => OrderingTerm(expression: t.name)]))
          .watch();

  Future<List<InventoryItem>> getLowStockItems() async {
    final all = await select(inventoryItems).get();
    return all.where((i) => i.currentStock <= i.lowStockThreshold).toList();
  }

  Future<int> insertItem(InventoryItemsCompanion item) =>
      into(inventoryItems).insert(item);
  Future<bool> updateItem(InventoryItemsCompanion item) =>
      update(inventoryItems).replace(item);
  Future<int> deleteItem(int id) =>
      (delete(inventoryItems)..where((t) => t.id.equals(id))).go();

  Future<void> adjustStock(int itemId, double delta, String type,
      {String? notes}) async {
    await transaction(() async {
      final item = await (select(inventoryItems)
                ..where((t) => t.id.equals(itemId)))
            .getSingle();
      final newStock = (item.currentStock + delta).clamp(0.0, double.infinity);
      await (update(inventoryItems)..where((t) => t.id.equals(itemId)))
          .write(InventoryItemsCompanion(currentStock: Value(newStock)));
      await into(inventoryTransactions).insert(
        InventoryTransactionsCompanion(
          itemId: Value(itemId),
          type: Value(type),
          quantity: Value(delta.abs()),
          notes: Value(notes),
        ),
      );
    });
  }

  Future<List<InventoryTransaction>> getTransactionsInRange(
      DateTime start, DateTime end,
      {String? type}) {
    final query = select(inventoryTransactions)
      ..where((t) => t.createdAt.isBetweenValues(start, end));
    if (type != null) {
      query.where((t) => t.type.equals(type));
    }
    query.orderBy([
      (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc)
    ]);
    return query.get();
  }
}

@DriftAccessor(tables: [Staff])
class StaffDao extends DatabaseAccessor<AppDatabase> with _$StaffDaoMixin {
  StaffDao(AppDatabase db) : super(db);

  Stream<List<StaffMember>> watchStaff({String? role, bool activeOnly = false}) {
    final query = select(staff);
    if (role != null) {
      query.where((t) => t.role.equals(role));
    }
    if (activeOnly) {
      query.where((t) => t.isActive.equals(true));
    }
    query.orderBy([(t) => OrderingTerm(expression: t.name)]);
    return query.watch();
  }

  Future<List<StaffMember>> getStaff({String? role, bool activeOnly = false}) {
    final query = select(staff);
    if (role != null) {
      query.where((t) => t.role.equals(role));
    }
    if (activeOnly) {
      query.where((t) => t.isActive.equals(true));
    }
    return query.get();
  }

  Future<StaffMember?> getStaffById(int id) =>
      (select(staff)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<int> insertStaff(StaffCompanion s) => into(staff).insert(s);
  Future<bool> updateStaff(StaffCompanion s) => update(staff).replace(s);

  Future<void> setActive(int id, bool active) =>
      (update(staff)..where((t) => t.id.equals(id)))
          .write(StaffCompanion(isActive: Value(active)));
}

@DriftAccessor(tables: [RecipeIngredients])
class RecipeDao extends DatabaseAccessor<AppDatabase> with _$RecipeDaoMixin {
  RecipeDao(AppDatabase db) : super(db);

  Stream<List<RecipeIngredient>> watchRecipe(int menuItemId) =>
      (select(recipeIngredients)
            ..where((t) => t.menuItemId.equals(menuItemId)))
          .watch();

  Future<List<RecipeIngredient>> getRecipe(int menuItemId) =>
      (select(recipeIngredients)
            ..where((t) => t.menuItemId.equals(menuItemId)))
          .get();

  Future<void> upsertIngredient(RecipeIngredientsCompanion c) =>
      into(recipeIngredients).insertOnConflictUpdate(c);

  Future<int> deleteIngredient(int id) =>
      (delete(recipeIngredients)..where((t) => t.id.equals(id))).go();
}

// ─────────────────────────────────────────────
// DATABASE
// ─────────────────────────────────────────────

@DriftDatabase(
  tables: [
    Categories,
    MenuItems,
    ModifierGroups,
    ModifierOptions,
    RestaurantTables,
    Orders,
    OrderItems,
    OrderItemModifiers,
    InventoryItems,
    InventoryTransactions,
    Staff,
    RecipeIngredients,
  ],
  daos: [MenuDao, TablesDao, OrdersDao, InventoryDao, StaffDao, RecipeDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(orders, orders.syncedAt);
      }
      if (from < 3) {
        await m.createTable(staff);
        await m.addColumn(orders, orders.waiterId);
        await m.addColumn(orders, orders.deliveryBoyId);
      }
      if (from < 4) {
        await m.createTable(recipeIngredients);
      }
    },
  );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'pos_database');
  }
}

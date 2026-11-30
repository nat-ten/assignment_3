import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'food_item.dart';
import 'food_plan.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('food_database.db');

    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
    );
  }

  //create tables
  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE food_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        cost REAL NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE food_plans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        budget REAL NOT NULL,
        cost REAL NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE food_plan_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        food_item_id INTEGER NOT NULL,
        order_plan_id INTEGER NOT NULL,
        quantity INTEGER NOT NULL DEFAULT 1,
        price REAL NOT NULL,

        FOREIGN KEY (order_plan_id)
          REFERENCES food_plans(id) ON DELETE CASCADE,

        FOREIGN KEY (food_item_id)
          REFERENCES food_items(id) ON DELETE RESTRICT,

        UNIQUE(food_item_id, order_plan_id)
      )
    ''');

    await _seedFoodItems(db);
  }

  Future<void> _seedFoodItems(Database db) async {
    final foods = [
      ['Margherita Pizza', 12.99],
      ['Pepperoni Pizza', 14.99],
      ['Hawaiian Pizza', 15.99],
      ['Lasagna', 15.99],
      ['Spaghetti & Meatballs', 13.99],
      ['Fettuccine Alfredo', 14.99],
      ['Chicken Parmesan', 16.99],
      ['Garlic Bread', 5.99],
      ['Caesar Salad', 8.99],
      ['Greek Salad', 9.99],
      ['Bruschetta', 7.99],
      ['Minestrone Soup', 6.99],
      ['Meatball Sub', 11.99],
      ['Chicken Panini', 12.99],
      ['Risotto', 15.99],
      ['Calzone', 13.99],
      ['Tiramisu', 7.99],
      ['Cheesecake', 6.99],
      ['Cannoli', 5.99],
      ['Italian Soda', 3.99],
    ];

    final batch = db.batch();

    for (final food in foods) {
      batch.insert('food_items', {
        'name': food[0],
        'cost': food[1],
      });
    }

    await batch.commit(noResult: true);
  }

  //get all foods
  Future<List<FoodItem>> getFoodItems() async {
    final db = await database;

    final result = await db.query(
      'food_items',
      orderBy: 'name ASC',
    );

    return result.map((e) => FoodItem.fromMap(e)).toList();
  }

  //add food item
  Future<int> insertFoodItem(FoodItem food) async {
    final db = await database;

    return db.insert('food_items', {
      'name': food.name,
      'cost': food.cost,
    });
  }

  //update food item
  Future<int> updateFoodItem(FoodItem food) async {
    final db = await database;

    return db.update(
      'food_items',
      {
        'name': food.name,
        'cost': food.cost,
      },
      where: 'id = ?',
      whereArgs: [food.id],
    );
  }

  //delete food item
  Future<int> deleteFoodItem(int id) async {
    final db = await database;

    return db.delete(
      'food_items',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  //group foods by id
  Map<int, int> _getItemQuantities(List<FoodItem> items) {
    final Map<int, int> quantities = {};

    for (final food in items) {
      final id = food.id!;

      quantities[id] = (quantities[id] ?? 0) + 1;
    }

    return quantities;
  }

  //save food plan
  Future<int> insertFoodPlan(FoodPlan plan) async {
    final db = await database;

    return db.transaction((txn) async {
      final planId = await txn.insert('food_plans', {
        'date': formatDate(plan.date!),
        'budget': plan.budget,
        'cost': plan.cost,
      });

      final quantities = _getItemQuantities(plan.items);

      for (final entry in quantities.entries) {
        final food = plan.items.firstWhere(
              (item) => item.id == entry.key,
        );

        await txn.insert('food_plan_items', {
          'food_item_id': food.id,
          'order_plan_id': planId,
          'quantity': entry.value,
          'price': food.cost,
        });
      }

      return planId;
    });
  }

  //sort food plan by date
  Future<Map<String, dynamic>?> getFoodPlanByDate(
      DateTime date) async {
    final db = await database;

    final plans = await db.query(
      'food_plans',
      where: 'date = ?',
      whereArgs: [formatDate(date)],
      orderBy: 'id DESC',
        limit: 1,
    );

    if (plans.isEmpty) return null;

    return getFoodPlanDetails(
      plans.first['id'] as int,
    );
  }

  //get all food plans
  Future<List<Map<String, dynamic>>> getAllFoodPlans() async {
    final db = await database;

    final plans = await db.query(
      'food_plans',
      orderBy: 'date DESC, id DESC',
    );

    final results = <Map<String, dynamic>>[];

    for (final plan in plans) {
      final details = await getFoodPlanDetails(
        plan['id'] as int,
      );

      if (details != null) {
        results.add(details);
      }
    }

    return results;
  }

  //get food plan details
  Future<Map<String, dynamic>?> getFoodPlanDetails(
      int planId) async {
    final db = await database;

    final plans = await db.query(
      'food_plans',
      where: 'id = ?',
      whereArgs: [planId],
    );

    if (plans.isEmpty) return null;

    final items = await db.rawQuery('''
      SELECT
        food_plan_items.food_item_id AS id,
        food_items.name,
        food_plan_items.price AS cost,
        food_plan_items.quantity

      FROM food_plan_items

      INNER JOIN food_items
        ON food_items.id = food_plan_items.food_item_id

      WHERE food_plan_items.order_plan_id = ?

      ORDER BY food_items.name ASC
    ''', [planId]);

    return {
      ...plans.first,
      'items': items,
    };
  }

  //update food plan
  Future<int> updateFoodPlan(FoodPlan plan) async {
    if (plan.id == null) return 0;

    final db = await database;

    return db.transaction((txn) async {
      final updated = await txn.update(
        'food_plans',
        {
          'date': formatDate(plan.date!),
          'budget': plan.budget,
          'cost': plan.cost,
        },
        where: 'id = ?',
        whereArgs: [plan.id],
      );

      //Remove previous food selections
      await txn.delete(
        'food_plan_items',
        where: 'order_plan_id = ?',
        whereArgs: [plan.id],
      );

      //Group the new food selections
      final quantities = _getItemQuantities(plan.items);

      //Insert one record per food item
      for (final entry in quantities.entries) {
        final food = plan.items.firstWhere(
              (item) => item.id == entry.key,
        );

        await txn.insert('food_plan_items', {
          'food_item_id': food.id,
          'order_plan_id': plan.id,
          'quantity': entry.value,
          'price': food.cost,
        });
      }

      return updated;
    });
  }

  //delete food plan
  Future<int> deleteFoodPlan(int id) async {
    final db = await database;

    return db.delete(
      'food_plans',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}

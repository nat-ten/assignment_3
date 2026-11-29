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

    return await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE food_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        cost DOUBLE NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE food_plans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date STRING NOT NULL,
        budget DOUBLE NOT NULL,
        cost DOUBLE NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE food_plan_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        food_item_id INTEGER NOT NULL,
        order_plan_id INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        price REAL NOT NULL,
        FOREIGN KEY (order_plan_id)
          REFERENCES order_plans(id) ON DELETE CASCADE,
        FOREIGN KEY (food_item_id)
          REFERENCES food_items(id) ON DELETE RESTRICT
      )
    ''');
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
      ['Italian Pop', 3.99],
    ];

    for (var food in foods) {
      await db.insert('food_items', {
        'name': food[0],
        'price': food[1],
      });
    }
  }

  Future<List<Map<String, dynamic>>> getFoodItems() async {
    final db = await instance.database;

    return await db.query(
      'food_items',
      orderBy: 'name ASC',
    );
  }
}

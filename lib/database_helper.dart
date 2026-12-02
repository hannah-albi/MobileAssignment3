import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static Database? _database;


  //getting the database or if one does not exist yet
  //initializing a new database
  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await initializeDatabase();
    return _database!;
  }

  //initializing the SQLite database
  Future<Database> initializeDatabase() async {
    String databasePath = await getDatabasesPath();
    String path = join(databasePath, 'McDonalds.db');

    return await openDatabase(
      path, version: 1, onCreate: createDatabase, onConfigure: (db) async {
      await db.execute('PRAGMA foreign_keys = ON');
    },);
  }

  //creating the three DB tables when first initialized
  Future<void> createDatabase(Database db, int version) async {
    //table for the 20 items
    await db.execute('''
    CREATE TABLE menu (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    price REAL NOT NULL CHECK (price >= 0)
    ) 
    ''');

    //table for user order targets
    await db.execute('''
    CREATE TABLE orderTarget (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    date TEXT NOT NULL,
    targetCost REAL NOT NULL CHECK (targetCost >= 0)
    )
    ''');

    //table for the user's full order
    await db.execute('''
    CREATE TABLE fullOrder (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    orderID INTEGER NOT NULL,
    itemID INTEGER,
    itemName TEXT NOT NULL,
    itemCost REAL NOT NULL CHECK (itemCost >= 0),
    FOREIGN KEY (orderID) REFERENCES orderTarget(id) ON DELETE CASCADE,
    FOREIGN KEY (itemID) REFERENCES menu(id) ON DELETE SET NULL
    )
    ''');

    //to only populate the menu table once when DB is first created
    await seededMenu(db);

  }

  //retrieving all food items from the menu table
  Future<List<Map<String, dynamic>>> getMenuItems() async {
    final db = await database;
    return await db.query('menu');
  }

  //saving user order plan with selected menu items
  Future<int> savedOrder(
      String date,
      double targetCost,
      List<Map<String, dynamic>> selectedMenuItems,
      ) async {
    final db = await database;

    return await db.transaction((txn) async {
      //adding the user's selected date and target cost for order
      final orderID = await txn.insert('orderTarget', {
        'date': date,
        'targetCost' : targetCost,
      });
      //adding the order's selected menu items
      for(final item in selectedMenuItems){
        await txn.insert('fullOrder', {
          'orderID' : orderID,
          'itemID' : item['id'],
          'itemName' : item['name'],
          'itemCost' : item['price'],
        });
      }
      return orderID;
    });
  }

  //getting all of the user's previously saved orders
  //by descending date
  Future<List<Map<String, dynamic>>> getOrders() async {
    final db = await database;
    return await db.query(
      'orderTarget',
      orderBy: 'date DESC, id DESC',
    );
  }

  //getting all orders saved for a specific date
  Future<List<Map<String, dynamic>>> getOrdersByDate(
      String date,
      ) async {
    final db = await database;

    return await db.query(
      'orderTarget',
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'id DESC',
    );
  }

  //getting all the menu items on the order
  Future<List<Map<String, dynamic>>> getOrderMenuItems(
      int orderID,
      ) async {
    final db = await database;

    return await db.query(
      'fullOrder',
      where: 'orderID = ?',
      whereArgs: [orderID],
    );
  }

  //adding a new item to the menu
  Future<int> addMenuItem(String name, double price) async {
    final db = await database;
    return await db.insert('menu', {
      'name': name,
      'price': price,
    });
  }

  //editing an existing menu item
  Future<int> editMenuItem(
      int itemID,
      String name,
      double price,
      ) async {
    final db = await database;

    return await db.update(
      'menu',
        { 'name' : name,
          'price' : price,

        },
      where: 'id = ?',
      whereArgs: [itemID],
    );
  }

  //deleting a menu item
  Future<int> deleteMenuItem(int itemID) async {
    final db = await database;
    return await db.delete(
      'menu',
      where: 'id = ?',
      whereArgs: [itemID],
    );
  }

  //updating an existing order plan and its selected menu items
  Future<void> updateSavedOrder(
      int orderID,
      String date,
      double targetCost,
      List<Map<String, dynamic>> selectedMenuItems,
      ) async {
    final db = await database;

    await db.transaction((txn) async {

      //updating the existing order's date and target cost
      final updatedRows = await txn.update(
        'orderTarget',
        {
          'date': date,
          'targetCost': targetCost,
        },
        where: 'id = ?',
        whereArgs: [orderID],
      );

      if (updatedRows == 0) {
        throw StateError('Order plan not found');
      }

      //removing the previously selected menu items
      await txn.delete(
        'fullOrder',
        where: 'orderID = ?',
        whereArgs: [orderID],
      );

      //saving the updated selection of menu items
      for (final item in selectedMenuItems) {
        await txn.insert(
          'fullOrder',
          {
            'orderID': orderID,
            'itemID': item['id'],
            'itemName': item['name'],
            'itemCost': item['price'],
          },
        );
      }
    });
  }

  //deleting an existing order plan
  Future<int> deleteSavedOrder(int orderID) async {
    final db = await database;

    return await db.delete(
      'orderTarget',
      where: 'id = ?',
      whereArgs: [orderID],
    );
  }

  //populating the menu table with 20 food items
  Future<void> seededMenu(Database db) async {
    final menuItems = [
      {'name': 'Big Mac', 'price': 7.99},
      {'name': 'McCrispy', 'price': 8.49},
      {'name': 'Medium Fries', 'price': 4.99},
      {'name': 'Bacon & Egg McMuffin', 'price': 5.99},
      {'name': 'Junior Chicken', 'price': 4.49},
      {'name': 'Small Coffee', 'price': 1.05},
      {'name': 'McDouble', 'price': 4.99},
      {'name': 'Hotcakes', 'price': 5.49},
      {'name': 'Oreo McFlurry', 'price': 5.99},
      {'name': 'Quarter Pounder with Cheese', 'price': 8.49},
      {'name': 'Hash Brown', 'price': 2.29},
      {'name': 'McChicken', 'price': 7.49},
      {'name': 'Sausage & Egg McGriddles', 'price': 6.49},
      {'name': 'Apple Pie', 'price': 1.99},
      {'name': '10-piece Chicken McNuggets', 'price': 9.99},
      {'name': 'Cheeseburger', 'price': 4.29},
      {'name': 'Large Fries', 'price': 5.79},
      {'name': 'Filet-O-Fish', 'price': 7.49},
      {'name': 'Sausage McMuffin', 'price': 4.49},
      {'name': 'Vanilla Cone', 'price': 1.99},
    ];

    //adding each menu item to the menu table
    for (final item in menuItems) {
      await db.insert('menu', item);
    }
  }
}
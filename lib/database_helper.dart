import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';
import 'models.dart';

// All database code is inside this class. No SQL is written anywhere else.
class DatabaseHelper {
  static Database? _database;

  // Opens the database the first time, then reuses it
  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }
    _database = await initDatabase();
    return _database!;
  }

  Future<Database> initDatabase() async {
    String path = '${await getDatabasesPath()}/campus_hazard.db';

    return await openDatabase(
      path,
      version: 2,
      onConfigure: (db) async {
        // makes SQLite check that category_id really exists
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: createTables,
      onUpgrade: upgradeDatabase,
    );
  }

  // Runs only once, the first time the app is installed
  Future<void> createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE hazards (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        location TEXT NOT NULL,
        description TEXT NOT NULL,
        severity TEXT NOT NULL,
        status TEXT NOT NULL,
        category_id INTEGER NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories (id)
      )
    ''');

    await createUsersTable(db);

    // Default categories so the dropdown is not empty
    List<String> names = [
      'Broken Facility',
      'Slippery Floor',
      'Fire Risk',
      'Electrical',
      'Flooding',
      'Lighting',
      'Other',
    ];
    for (var name in names) {
      await db.insert('categories', {'name': name});
    }
  }

  // The users table was added in version 2
  Future<void> createUsersTable(Database db) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL
      )
    ''');
  }

  // Runs when an older database is opened by the newer app,
  // so existing reports are kept
  Future<void> upgradeDatabase(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await createUsersTable(db);
    }
  }

  // ---------- READ ----------

  Future<List<Category>> getCategories() async {
    final db = await database;
    List<Map<String, dynamic>> rows = await db.query('categories');

    List<Category> list = [];
    for (var row in rows) {
      list.add(Category.fromMap(row));
    }
    return list;
  }

  // Gets hazards together with their category name (JOIN).
  // status = 'All' gives everything, otherwise only that status.
  Future<List<Hazard>> getHazards(String status) async {
    final db = await database;
    List<Map<String, dynamic>> rows;

    if (status == 'All') {
      rows = await db.rawQuery(
        'SELECT hazards.*, categories.name AS category_name '
        'FROM hazards JOIN categories ON hazards.category_id = categories.id '
        'ORDER BY hazards.id DESC',
      );
    } else {
      rows = await db.rawQuery(
        'SELECT hazards.*, categories.name AS category_name '
        'FROM hazards JOIN categories ON hazards.category_id = categories.id '
        'WHERE hazards.status = ? '
        'ORDER BY hazards.id DESC',
        [status],
      );
    }

    List<Hazard> list = [];
    for (var row in rows) {
      list.add(Hazard.fromMap(row));
    }
    return list;
  }

  // ---------- CREATE ----------

  Future<int> insertHazard(Hazard hazard) async {
    final db = await database;
    return await db.insert('hazards', hazard.toMap());
  }

  // ---------- UPDATE ----------

  Future<int> updateHazard(Hazard hazard) async {
    final db = await database;
    return await db.update(
      'hazards',
      hazard.toMap(),
      where: 'id = ?',
      whereArgs: [hazard.id],
    );
  }

  // ---------- DELETE ----------

  Future<int> deleteHazard(int id) async {
    final db = await database;
    return await db.delete(
      'hazards',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ---------- USERS ----------

  // Passwords are never stored as plain text
  String hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  Future<bool> emailExists(String email) async {
    final db = await database;
    List<Map<String, dynamic>> rows = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
    );
    return rows.isNotEmpty;
  }

  // REGISTER
  Future<int> registerUser(String name, String email, String password) async {
    final db = await database;
    User user = User(name: name, email: email, password: hashPassword(password));
    return await db.insert('users', user.toMap());
  }

  // LOGIN: returns the user if email and password match, otherwise null
  Future<User?> loginUser(String email, String password) async {
    final db = await database;
    List<Map<String, dynamic>> rows = await db.query(
      'users',
      where: 'email = ? AND password = ?',
      whereArgs: [email, hashPassword(password)],
    );
    if (rows.isEmpty) {
      return null;
    }
    return User.fromMap(rows.first);
  }
}

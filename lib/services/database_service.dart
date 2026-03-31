import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart';
import '../models/expense.dart';
import '../models/vendor_mapping.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  // In-memory storage for web platform
  final List<Expense> _inMemoryExpenses = [];
  final List<VendorMapping> _inMemoryVendorMappings = [];

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await initDatabase();
    return _database!;
  }

  Future<Database> initDatabase() async {
    if (kIsWeb) {
      throw UnsupportedError('Database not supported on web platform');
    }
    String path = join(await getDatabasesPath(), 'spend_cube.db');
    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDatabase,
      onUpgrade: _upgradeDatabase,
    );
  }

  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount REAL NOT NULL,
        category TEXT NOT NULL,
        date TEXT NOT NULL,
        description TEXT,
        bankMessage TEXT,
        vendor TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE vendor_mappings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        vendorName TEXT NOT NULL,
        normalizedName TEXT NOT NULL UNIQUE,
        category TEXT NOT NULL,
        usageCount INTEGER DEFAULT 1,
        lastUsed TEXT NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');
  }

  Future<void> _upgradeDatabase(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add vendor column to expenses table
      await db.execute('ALTER TABLE expenses ADD COLUMN vendor TEXT');

      // Create vendor_mappings table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS vendor_mappings (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          vendorName TEXT NOT NULL,
          normalizedName TEXT NOT NULL UNIQUE,
          category TEXT NOT NULL,
          usageCount INTEGER DEFAULT 1,
          lastUsed TEXT NOT NULL,
          createdAt TEXT NOT NULL
        )
      ''');
    }
  }

  // ──────────────────────────────
  // EXPENSE OPERATIONS
  // ──────────────────────────────

  Future<int> insertExpense(Expense expense) async {
    if (kIsWeb) {
      _inMemoryExpenses.add(expense);
      return _inMemoryExpenses.length;
    }
    final db = await database;
    return await db.insert('expenses', expense.toMap());
  }

  Future<List<Expense>> getAllExpenses() async {
    if (kIsWeb) {
      final expenses = List<Expense>.from(_inMemoryExpenses);
      expenses.sort((a, b) => b.date.compareTo(a.date));
      return expenses;
    }
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'expenses',
      orderBy: 'date DESC',
    );
    return List.generate(maps.length, (i) => Expense.fromMap(maps[i]));
  }

  Future<List<Expense>> getExpensesByCategory(String category) async {
    if (kIsWeb) {
      return _inMemoryExpenses
          .where((e) => e.category == category)
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));
    }
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'expenses',
      where: 'category = ?',
      whereArgs: [category],
      orderBy: 'date DESC',
    );
    return List.generate(maps.length, (i) => Expense.fromMap(maps[i]));
  }

  Future<Map<String, double>> getCategoryWiseSpending() async {
    if (kIsWeb) {
      Map<String, double> result = {};
      for (var expense in _inMemoryExpenses) {
        double? existing = result[expense.category];
        if (existing != null) {
          result[expense.category] = existing + expense.amount;
        } else {
          result[expense.category] = expense.amount;
        }
      }
      return result;
    }
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT category, SUM(amount) as total
      FROM expenses
      GROUP BY category
      ORDER BY total DESC
    ''');

    Map<String, double> result = {};
    for (var map in maps) {
      result[map['category'] as String] = (map['total'] as num).toDouble();
    }
    return result;
  }

  Future<double> getTotalSpending() async {
    if (kIsWeb) {
      return _inMemoryExpenses.fold<double>(0.0, (double sum, expense) => sum + expense.amount);
    }
    final db = await database;
    final result = await db.rawQuery('SELECT SUM(amount) as total FROM expenses');
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<void> deleteExpense(int id) async {
    if (kIsWeb) {
      if (id > 0 && id <= _inMemoryExpenses.length) {
        _inMemoryExpenses.removeAt(id - 1);
      }
      return;
    }
    final db = await database;
    await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  Future<Map<String, double>> getMonthlySpending(int year, int month) async {
    if (kIsWeb) {
      Map<String, double> result = {};
      for (var expense in _inMemoryExpenses) {
        if (expense.date.year == year && expense.date.month == month) {
          result[expense.category] = (result[expense.category] ?? 0) + expense.amount;
        }
      }
      return result;
    }
    final db = await database;
    final startDate = DateTime(year, month, 1).toIso8601String();
    final endDate = DateTime(year, month + 1, 1).toIso8601String();
    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT category, SUM(amount) as total
      FROM expenses
      WHERE date >= ? AND date < ?
      GROUP BY category
      ORDER BY total DESC
    ''', [startDate, endDate]);

    Map<String, double> result = {};
    for (var map in maps) {
      result[map['category'] as String] = (map['total'] as num).toDouble();
    }
    return result;
  }

  Future<double> getMonthlyTotal(int year, int month) async {
    if (kIsWeb) {
      return _inMemoryExpenses
          .where((e) => e.date.year == year && e.date.month == month)
          .fold<double>(0.0, (sum, e) => sum + e.amount);
    }
    final db = await database;
    final startDate = DateTime(year, month, 1).toIso8601String();
    final endDate = DateTime(year, month + 1, 1).toIso8601String();
    final result = await db.rawQuery(
      'SELECT SUM(amount) as total FROM expenses WHERE date >= ? AND date < ?',
      [startDate, endDate],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<List<Expense>> getRecentExpenses({int limit = 5}) async {
    if (kIsWeb) {
      final sorted = List<Expense>.from(_inMemoryExpenses)
        ..sort((a, b) => b.date.compareTo(a.date));
      return sorted.take(limit).toList();
    }
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'expenses',
      orderBy: 'date DESC',
      limit: limit,
    );
    return List.generate(maps.length, (i) => Expense.fromMap(maps[i]));
  }

  Future<Map<String, double>> getDailySpendingForMonth(int year, int month) async {
    final expenses = kIsWeb
        ? _inMemoryExpenses.where((e) => e.date.year == year && e.date.month == month).toList()
        : await () async {
            final db = await database;
            final startDate = DateTime(year, month, 1).toIso8601String();
            final endDate = DateTime(year, month + 1, 1).toIso8601String();
            final maps = await db.query(
              'expenses',
              where: 'date >= ? AND date < ?',
              whereArgs: [startDate, endDate],
            );
            return maps.map((m) => Expense.fromMap(m)).toList();
          }();

    Map<String, double> daily = {};
    for (var expense in expenses) {
      final key = '${expense.date.day}';
      daily[key] = (daily[key] ?? 0) + expense.amount;
    }
    return daily;
  }

  // ──────────────────────────────
  // VENDOR MAPPING OPERATIONS
  // ──────────────────────────────

  Future<int> insertVendorMapping(VendorMapping mapping) async {
    if (kIsWeb) {
      _inMemoryVendorMappings.add(mapping);
      return _inMemoryVendorMappings.length;
    }
    final db = await database;
    return await db.insert(
      'vendor_mappings',
      mapping.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<VendorMapping?> getVendorMapping(String normalizedName) async {
    if (kIsWeb) {
      try {
        return _inMemoryVendorMappings
            .firstWhere((m) => m.normalizedName == normalizedName);
      } catch (_) {
        return null;
      }
    }
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'vendor_mappings',
      where: 'normalizedName = ?',
      whereArgs: [normalizedName],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return VendorMapping.fromMap(maps.first);
  }

  Future<List<VendorMapping>> getAllVendorMappings() async {
    if (kIsWeb) {
      return List<VendorMapping>.from(_inMemoryVendorMappings);
    }
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'vendor_mappings',
      orderBy: 'usageCount DESC',
    );
    return List.generate(maps.length, (i) => VendorMapping.fromMap(maps[i]));
  }

  Future<void> updateVendorMapping(VendorMapping mapping) async {
    if (kIsWeb) {
      final index = _inMemoryVendorMappings
          .indexWhere((m) => m.normalizedName == mapping.normalizedName);
      if (index != -1) {
        _inMemoryVendorMappings[index] = mapping;
      }
      return;
    }
    final db = await database;
    await db.update(
      'vendor_mappings',
      mapping.toMap(),
      where: 'id = ?',
      whereArgs: [mapping.id],
    );
  }

  Future<void> incrementVendorUsage(String normalizedName) async {
    if (kIsWeb) {
      final index = _inMemoryVendorMappings
          .indexWhere((m) => m.normalizedName == normalizedName);
      if (index != -1) {
        final old = _inMemoryVendorMappings[index];
        _inMemoryVendorMappings[index] = old.copyWith(
          usageCount: old.usageCount + 1,
          lastUsed: DateTime.now(),
        );
      }
      return;
    }
    final db = await database;
    await db.rawUpdate('''
      UPDATE vendor_mappings 
      SET usageCount = usageCount + 1, lastUsed = ?
      WHERE normalizedName = ?
    ''', [DateTime.now().toIso8601String(), normalizedName]);
  }

  Future<void> deleteVendorMapping(int id) async {
    if (kIsWeb) {
      _inMemoryVendorMappings.removeWhere((m) => m.id == id);
      return;
    }
    final db = await database;
    await db.delete('vendor_mappings', where: 'id = ?', whereArgs: [id]);
  }

  // ──────────────────────────────
  // BUDGET
  // ──────────────────────────────

  Future<int> getMonthlyTransactionCount(int year, int month) async {
    if (kIsWeb) {
      return _inMemoryExpenses
          .where((e) => e.date.year == year && e.date.month == month)
          .length;
    }
    final db = await database;
    final startDate = DateTime(year, month, 1).toIso8601String();
    final endDate = DateTime(year, month + 1, 1).toIso8601String();
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM expenses WHERE date >= ? AND date < ?',
      [startDate, endDate],
    );
    return (result.first['count'] as int?) ?? 0;
  }
}

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/meal_entry.dart';

/// PlateDay 本地 SQLite 数据库封装。
class MealDatabase {
  static const _dbName = 'plateday.db';
  static const _dbVersion = 1;
  static const _table = 'meal_entries';

  Database? _db;

  Future<Database> _open() async {
    if (_db != null) return _db!;
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, _dbName);
    _db = await openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_table (
            id TEXT PRIMARY KEY,
            date_key TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            meal_type TEXT NOT NULL,
            title TEXT NOT NULL,
            note TEXT NOT NULL,
            sticker_path TEXT NOT NULL,
            original_path TEXT NOT NULL,
            rotation_deg REAL NOT NULL DEFAULT 0,
            width INTEGER NOT NULL DEFAULT 0,
            height INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_meal_entries_date_key ON $_table(date_key)',
        );
      },
    );
    return _db!;
  }

  Future<void> insertMeal(MealEntry entry) async {
    final db = await _open();
    await db.insert(
      _table,
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteMeal(String id) async {
    final db = await _open();
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<MealEntry>> getMealsByDate(String dateKey) async {
    final db = await _open();
    final rows = await db.query(
      _table,
      where: 'date_key = ?',
      whereArgs: [dateKey],
      orderBy: 'created_at ASC',
    );
    return rows.map(MealEntry.fromMap).toList();
  }

  /// 查询某月（前缀 YYYY-MM）的所有饮食贴纸记录，按时间倒序。
  Future<List<MealEntry>> getMealsByMonth(String yearMonthPrefix) async {
    final db = await _open();
    final rows = await db.query(
      _table,
      where: 'date_key LIKE ?',
      whereArgs: ['$yearMonthPrefix%'],
      orderBy: 'created_at DESC',
    );
    return rows.map(MealEntry.fromMap).toList();
  }

  /// 查询总记录数，用于「我的」页面统计。
  Future<int> getTotalCount() async {
    final db = await _open();
    final result = await db.rawQuery('SELECT COUNT(*) AS cnt FROM $_table');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}

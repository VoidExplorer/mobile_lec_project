import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/habit.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _db;

  DatabaseHelper._();

  @visibleForTesting
  static void setDatabaseForTesting(Database? database) {
    _db = database;
  }

  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await openDatabase(
      join(await getDatabasesPath(), 'habits.db'),
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE habits (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT,
            isCompleted INTEGER,
            reminderHour INTEGER,
            reminderMinute INTEGER,
            reminderEnabled INTEGER NOT NULL DEFAULT 0,
            reminderDays TEXT NOT NULL DEFAULT '1,2,3,4,5,6,7'
          )
        ''');
        await db.insert('habits', {'title': 'Drink 2L Water', 'isCompleted': 0});
        await db.insert('habits', {'title': 'Morning Exercise', 'isCompleted': 1});
        await db.insert('habits', {'title': 'Read 10 pages', 'isCompleted': 0});
      },
      onUpgrade: upgradeSchema,
    );
    return _db!;
  }

  @visibleForTesting
  static Future<void> upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE habits ADD COLUMN reminderHour INTEGER');
      await db.execute('ALTER TABLE habits ADD COLUMN reminderMinute INTEGER');
      await db.execute(
        'ALTER TABLE habits ADD COLUMN reminderEnabled INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        "ALTER TABLE habits ADD COLUMN reminderDays TEXT NOT NULL DEFAULT '1,2,3,4,5,6,7'",
      );
    }
  }

  Future<List<Habit>> getHabits() async {
    final data = await (await db).query('habits');
    return data.map((e) => Habit.fromMap(e)).toList();
  }

  Future<Habit> addHabit(Habit habit) async {
    final id = await (await db).insert('habits', habit.toMap());
    return habit.copyWith(id: id);
  }

  Future<void> updateHabit(Habit habit) async {
    await (await db).update(
      'habits',
      habit.toMap(),
      where: 'id = ?',
      whereArgs: [habit.id],
    );
  }

  Future<void> deleteHabit(int id) async {
    await (await db).delete('habits', where: 'id = ?', whereArgs: [id]);
  }
}

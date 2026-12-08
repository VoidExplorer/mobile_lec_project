import 'dart:io';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/habit.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _db;

  DatabaseHelper._();

  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await openDatabase(
      join(await getDatabasesPath(), 'habits.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE habits (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT, isCompleted INTEGER)',
        );
        await db.insert('habits', {'title': 'Drink 2L Water', 'isCompleted': 0});
        await db.insert('habits', {'title': 'Morning Exercise', 'isCompleted': 1});
        await db.insert('habits', {'title': 'Read 10 pages', 'isCompleted': 0});
      },
    );
    return _db!;
  }

  Future<List<Habit>> getHabits() async {
    final data = await (await db).query('habits');
    return data.map((e) => Habit.fromMap(e)).toList();
  }

  Future<void> addHabit(String title) async {
    await (await db).insert('habits', {'title': title, 'isCompleted': 0});
  }

  Future<void> updateHabit(Habit habit) async {
    await (await db).update('habits', habit.toMap(), where: 'id = ?', whereArgs: [habit.id]);
  }

  Future<void> deleteHabit(int id) async {
    await (await db).delete('habits', where: 'id = ?', whereArgs: [id]);
  }
}

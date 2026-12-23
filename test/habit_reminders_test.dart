import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_lec_project/db/database_helper.dart';
import 'package:mobile_lec_project/models/habit.dart';
import 'package:mobile_lec_project/pages/habits_page.dart';
import 'package:mobile_lec_project/services/notification_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('UTC'));
  });

  group('Habit model', () {
    test('round-trips reminder fields through toMap and fromMap', () {
      final habit = Habit(
        id: 42,
        title: 'Meditate',
        isCompleted: false,
        reminderHour: 7,
        reminderMinute: 30,
        reminderEnabled: true,
        reminderDays: [5, 1, 3],
      );

      final restored = Habit.fromMap(habit.toMap());
      expect(restored.id, 42);
      expect(restored.title, 'Meditate');
      expect(restored.isCompleted, false);
      expect(restored.reminderHour, 7);
      expect(restored.reminderMinute, 30);
      expect(restored.reminderEnabled, true);
      expect(restored.reminderDays, [1, 3, 5]);
      expect(restored.hasReminder, true);
      expect(restored.isDaily, false);
      expect(restored.formatDaysLabel(), 'Mon, Wed, Fri');
    });

    test('handles legacy map without reminder columns', () {
      final habit = Habit.fromMap({
        'id': 1,
        'title': 'Drink Water',
        'isCompleted': 1,
      });

      expect(habit.hasReminder, false);
      expect(habit.isCompleted, true);
      expect(habit.reminderEnabled, false);
      expect(habit.reminderHour, isNull);
      expect(habit.reminderMinute, isNull);
      expect(habit.reminderDays, Habit.allDays);
      expect(habit.formatDaysLabel(), 'Every day');
    });

    test('formats weekdays and weekends labels', () {
      expect(
        Habit(title: 'Work', reminderDays: [1, 2, 3, 4, 5]).formatDaysLabel(),
        'Weekdays',
      );
      expect(
        Habit(title: 'Rest', reminderDays: [6, 7]).formatDaysLabel(),
        'Weekends',
      );
    });
  });

  group('DatabaseHelper migration', () {
    test('upgrades v1 schema to v2 without losing existing rows', () async {
      final memDb = await openDatabase(inMemoryDatabasePath);
      await memDb.execute(
        'CREATE TABLE habits (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT, isCompleted INTEGER)',
      );
      await memDb.insert('habits', {'title': 'Legacy Habit', 'isCompleted': 1});

      await DatabaseHelper.upgradeSchema(memDb, 1, 2);
      final rows = await memDb.query('habits');
      await memDb.close();

      expect(rows.length, 1);
      final habit = Habit.fromMap(rows.first);
      expect(habit.title, 'Legacy Habit');
      expect(habit.isCompleted, true);
      expect(habit.reminderEnabled, false);
      expect(habit.reminderDays, Habit.allDays);
    });
  });

  group('NotificationService schedule calculations', () {
    test('nextDailyInstance picks today if time is still ahead', () {
      final now = tz.TZDateTime(tz.local, 2026, 12, 23, 8, 0);
      final next = NotificationService.nextDailyInstance(9, 30, now: now);
      expect(next, tz.TZDateTime(tz.local, 2026, 12, 23, 9, 30));
    });

    test('nextDailyInstance picks tomorrow if time has passed', () {
      final now = tz.TZDateTime(tz.local, 2026, 12, 23, 10, 0);
      final next = NotificationService.nextDailyInstance(9, 30, now: now);
      expect(next, tz.TZDateTime(tz.local, 2026, 12, 24, 9, 30));
    });

    test('nextWeeklyInstance advances to matching future weekday', () {
      // 2026-12-23 is a Wednesday (weekday = 3)
      final now = tz.TZDateTime(tz.local, 2026, 12, 23, 10, 0);
      expect(now.weekday, DateTime.wednesday);

      final sameDayPassed = NotificationService.nextWeeklyInstance(
        DateTime.wednesday,
        9,
        0,
        now: now,
      );
      expect(sameDayPassed, tz.TZDateTime(tz.local, 2026, 12, 30, 9, 0));

      final friday = NotificationService.nextWeeklyInstance(
        DateTime.friday,
        8,
        15,
        now: now,
      );
      expect(friday, tz.TZDateTime(tz.local, 2026, 12, 25, 8, 15));
    });
  });

  testWidgets('Add Habit dialog prompts for reminder time and repeat days', (
    WidgetTester tester,
  ) async {
    late Database memDb;
    await tester.runAsync(() async {
      memDb = await openDatabase(
        inMemoryDatabasePath,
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
        },
      );
      DatabaseHelper.setDatabaseForTesting(memDb);
    });
    addTearDown(() async {
      DatabaseHelper.setDatabaseForTesting(null);
      await memDb.close();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: HabitsPage(),
      ),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add habit'));
    await tester.pumpAndSettle();

    expect(find.text('Add Habit'), findsOneWidget);
    expect(find.text('Remind me'), findsOneWidget);
    expect(find.text('Reminder time'), findsOneWidget);
    expect(find.text('Every day'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Stretch');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    // Flush the sequential real-I/O steps (addHabit -> scheduleHabitReminder -> getHabits).
    for (var i = 0; i < 20; i++) {
      if (find.text('Add Habit').evaluate().isEmpty) break;
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(find.text('Add Habit'), findsNothing);
    expect(await tester.runAsync(() => memDb.query('habits')), hasLength(1));
    expect(find.text('Stretch'), findsOneWidget);
    expect(find.textContaining('Every day'), findsOneWidget);
    expect(find.textContaining('9:00 AM'), findsOneWidget);
  });
}

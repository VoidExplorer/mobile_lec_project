import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/habit.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._();

  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const _channelId = 'habit_reminders';
  static const _channelName = 'Habit Reminders';
  static const _channelDescription = 'Scheduled reminders for your habits.';

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> init() async {
    if (_initialized || !_isAndroid) return;

    tz.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('UTC'));
    }

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );

    try {
      await _plugin.initialize(settings: settings);
      _initialized = true;
    } on MissingPluginException {
      // No platform plugin registered (e.g. headless tests).
    } on PlatformException {
      // Leave uninitialized so calls stay safe no-ops.
    } on Error {
      // In tests, FlutterLocalNotificationsPlatform.instance may be unset.
    }
  }

  Future<bool> scheduleHabitReminder(Habit habit) async {
    final id = habit.id;
    if (id == null || !_isAndroid) return false;

    if (!_initialized) {
      await init();
      if (!_initialized) return false;
    }

    await cancelHabitReminder(id);
    if (!habit.hasReminder) return true;

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission() ?? true;
    if (!granted) return false;

    final canExact = await android?.canScheduleExactNotifications() ?? false;
    final scheduleMode = canExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
    );

    final hour = habit.reminderHour!;
    final minute = habit.reminderMinute!;
    final body = 'Time for your habit: ${habit.title}';

    if (habit.isDaily) {
      await _plugin.zonedSchedule(
        id: id * 10,
        title: 'Habit Reminder',
        body: body,
        scheduledDate: nextDailyInstance(hour, minute),
        notificationDetails: details,
        androidScheduleMode: scheduleMode,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: '$id',
      );
    } else {
      for (final weekday in habit.reminderDays) {
        await _plugin.zonedSchedule(
          id: id * 10 + weekday,
          title: 'Habit Reminder',
          body: body,
          scheduledDate: nextWeeklyInstance(weekday, hour, minute),
          notificationDetails: details,
          androidScheduleMode: scheduleMode,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          payload: '$id',
        );
      }
    }

    return true;
  }

  Future<void> cancelHabitReminder(int habitId) async {
    if (!_isAndroid || !_initialized) return;

    await _plugin.cancel(id: habitId * 10);
    for (var weekday = 1; weekday <= 7; weekday++) {
      await _plugin.cancel(id: habitId * 10 + weekday);
    }
  }

  @visibleForTesting
  static tz.TZDateTime nextDailyInstance(
    int hour,
    int minute, {
    tz.TZDateTime? now,
  }) {
    final current = now ?? tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      current.year,
      current.month,
      current.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(current)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  @visibleForTesting
  static tz.TZDateTime nextWeeklyInstance(
    int weekday,
    int hour,
    int minute, {
    tz.TZDateTime? now,
  }) {
    final current = now ?? tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      current.year,
      current.month,
      current.day,
      hour,
      minute,
    );
    while (scheduled.weekday != weekday || !scheduled.isAfter(current)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}

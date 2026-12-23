class Habit {
  static const List<int> allDays = [1, 2, 3, 4, 5, 6, 7];

  final int? id;
  final String title;
  bool isCompleted;
  int? reminderHour;
  int? reminderMinute;
  bool reminderEnabled;
  List<int> reminderDays;

  Habit({
    this.id,
    required this.title,
    this.isCompleted = false,
    this.reminderHour,
    this.reminderMinute,
    this.reminderEnabled = false,
    List<int>? reminderDays,
  }) : reminderDays = _normalizeDays(reminderDays);

  static List<int> _normalizeDays(List<int>? days) {
    if (days == null || days.isEmpty) return List<int>.from(allDays);
    final unique = days.where((d) => d >= 1 && d <= 7).toSet().toList()..sort();
    return unique.isEmpty ? List<int>.from(allDays) : unique;
  }

  bool get hasReminder =>
      reminderEnabled &&
      reminderHour != null &&
      reminderMinute != null &&
      reminderDays.isNotEmpty;

  bool get isDaily => reminderDays.length == 7;

  Habit copyWith({
    int? id,
    String? title,
    bool? isCompleted,
    int? reminderHour,
    int? reminderMinute,
    bool? reminderEnabled,
    List<int>? reminderDays,
    bool clearReminderTime = false,
  }) {
    return Habit(
      id: id ?? this.id,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
      reminderHour: clearReminderTime ? null : (reminderHour ?? this.reminderHour),
      reminderMinute:
          clearReminderTime ? null : (reminderMinute ?? this.reminderMinute),
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderDays: reminderDays ?? this.reminderDays,
    );
  }

  Map<String, dynamic> toMap() {
    final sortedDays = List<int>.from(reminderDays)..sort();
    return {
      if (id != null) 'id': id,
      'title': title,
      'isCompleted': isCompleted ? 1 : 0,
      'reminderHour': reminderHour,
      'reminderMinute': reminderMinute,
      'reminderEnabled': reminderEnabled ? 1 : 0,
      'reminderDays': sortedDays.join(','),
    };
  }

  factory Habit.fromMap(Map<String, dynamic> map) {
    final rawDays = map['reminderDays'];
    List<int>? parsedDays;
    if (rawDays is String && rawDays.trim().isNotEmpty) {
      parsedDays = rawDays
          .split(',')
          .map((s) => int.tryParse(s.trim()))
          .whereType<int>()
          .toList();
    }

    return Habit(
      id: map['id'] as int?,
      title: map['title'] as String,
      isCompleted: map['isCompleted'] == 1,
      reminderHour: map['reminderHour'] as int?,
      reminderMinute: map['reminderMinute'] as int?,
      reminderEnabled: map['reminderEnabled'] == 1,
      reminderDays: parsedDays,
    );
  }

  String formatDaysLabel() {
    const names = {
      1: 'Mon',
      2: 'Tue',
      3: 'Wed',
      4: 'Thu',
      5: 'Fri',
      6: 'Sat',
      7: 'Sun',
    };
    final sorted = List<int>.from(reminderDays)..sort();
    if (sorted.length == 7) return 'Every day';
    if (sorted.length == 5 &&
        sorted[0] == 1 &&
        sorted[1] == 2 &&
        sorted[2] == 3 &&
        sorted[3] == 4 &&
        sorted[4] == 5) {
      return 'Weekdays';
    }
    if (sorted.length == 2 && sorted[0] == 6 && sorted[1] == 7) {
      return 'Weekends';
    }
    return sorted.map((d) => names[d] ?? '').where((s) => s.isNotEmpty).join(', ');
  }
}

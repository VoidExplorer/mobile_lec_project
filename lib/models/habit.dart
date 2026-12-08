class Habit {
  final int? id;
  final String title;
  bool isCompleted;

  Habit({this.id, required this.title, this.isCompleted = false});

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'title': title,
        'isCompleted': isCompleted ? 1 : 0,
      };

  factory Habit.fromMap(Map<String, dynamic> map) => Habit(
        id: map['id'],
        title: map['title'],
        isCompleted: map['isCompleted'] == 1,
      );
}

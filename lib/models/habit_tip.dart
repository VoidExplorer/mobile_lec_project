class HabitTip {
  const HabitTip({
    required this.id,
    required this.title,
    required this.description,
  });

  final int id;
  final String title;
  final String description;

  factory HabitTip.fromJson(Map<String, dynamic> json) {
    return HabitTip(
      id: json['id'] as int,
      title: json['title'] as String,
      description: json['description'] as String,
    );
  }
}

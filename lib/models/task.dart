class Task {
  int? id;
  String title;
  DateTime date;
  bool isCompleted;
  String priority; // 'High', 'Medium', 'Low'

  Task({
    this.id,
    required this.title,
    required this.date,
    required this.isCompleted,
    required this.priority,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'date': date.toIso8601String(),
      'isCompleted': isCompleted ? 1 : 0,
      'priority': priority,
    };
  }

  factory Task.fromMap(Map<String, dynamic> map) {
    return Task(
      id: map['id'],
      title: map['title'],
      date: DateTime.parse(map['date']),
      isCompleted: map['isCompleted'] == 1,
      priority: map['priority'],
    );
  }
}

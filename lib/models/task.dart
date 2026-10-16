import 'ids.dart';

/// Stored in the database by [name]. Declared from most to least urgent, so
/// [index] sorts by urgency.
enum TaskPriority {
  high,
  medium,
  low;

  /// Reads a stored or imported value. Accepts the Polish words older
  /// versions stored; anything unknown becomes [medium].
  static TaskPriority parse(Object? value) {
    final v = value?.toString().trim();
    for (final p in values) {
      if (p.name == v) return p;
    }
    return switch (v) {
      'Ważne' => high,
      'Niskie' => low,
      _ => medium,
    };
  }
}

class Task {
  int? id;

  /// Stable identity that survives backup and restore.
  String uuid;
  String title;

  /// Due date. Only the day matters.
  DateTime date;
  bool isCompleted;
  TaskPriority priority;

  /// When to show a notification, if the user asked for one.
  DateTime? reminderAt;

  Task({
    this.id,
    String? uuid,
    required this.title,
    required this.date,
    required this.isCompleted,
    this.priority = TaskPriority.medium,
    this.reminderAt,
  }) : uuid = uuid ?? generateUuid();

  Task copyWith({bool? isCompleted}) => Task(
        id: id,
        uuid: uuid,
        title: title,
        date: date,
        isCompleted: isCompleted ?? this.isCompleted,
        priority: priority,
        reminderAt: reminderAt,
      );

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'uuid': uuid,
      'title': title,
      'date': date.toIso8601String(),
      'isCompleted': isCompleted ? 1 : 0,
      'priority': priority.name,
      'reminderAt': reminderAt?.toIso8601String(),
    };
  }

  factory Task.fromMap(Map<String, dynamic> map) {
    final reminderAt = map['reminderAt'];
    return Task(
      id: map['id'],
      uuid: map['uuid'],
      title: map['title'],
      date: DateTime.parse(map['date']),
      isCompleted: map['isCompleted'] == 1,
      priority: TaskPriority.parse(map['priority']),
      reminderAt: reminderAt is String ? DateTime.tryParse(reminderAt) : null,
    );
  }
}

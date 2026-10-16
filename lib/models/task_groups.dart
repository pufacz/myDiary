import 'task.dart';

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

int _byDateThenPriority(Task a, Task b) {
  final byDate = _day(a.date).compareTo(_day(b.date));
  if (byDate != 0) return byDate;
  final byPriority = a.priority.index.compareTo(b.priority.index);
  if (byPriority != 0) return byPriority;
  return a.title.compareTo(b.title);
}

/// The sections of the task list, each in display order.
class TaskGroups {
  final List<Task> overdue;
  final List<Task> today;
  final List<Task> upcoming;

  /// Completed tasks, most recent due date first.
  final List<Task> done;

  const TaskGroups._(this.overdue, this.today, this.upcoming, this.done);

  factory TaskGroups.of(Iterable<Task> tasks, DateTime now) {
    final today = _day(now);
    final overdue = <Task>[], dueToday = <Task>[], upcoming = <Task>[];
    final done = <Task>[];
    for (final task in tasks) {
      final day = _day(task.date);
      if (task.isCompleted) {
        done.add(task);
      } else if (day.isBefore(today)) {
        overdue.add(task);
      } else if (day == today) {
        dueToday.add(task);
      } else {
        upcoming.add(task);
      }
    }
    overdue.sort(_byDateThenPriority);
    dueToday.sort(_byDateThenPriority);
    upcoming.sort(_byDateThenPriority);
    done.sort((a, b) => _byDateThenPriority(b, a));
    return TaskGroups._(overdue, dueToday, upcoming, done);
  }

  /// Open high-priority tasks that are overdue or due today or tomorrow —
  /// what the diary's banner shows.
  static List<Task> importantSoon(Iterable<Task> tasks, DateTime now) {
    final tomorrow = _day(now).add(const Duration(days: 1));
    return tasks
        .where((t) =>
            !t.isCompleted &&
            t.priority == TaskPriority.high &&
            !_day(t.date).isAfter(tomorrow))
        .toList()
      ..sort(_byDateThenPriority);
  }

  /// Whether [task] was due before the day of [now].
  static bool isOverdue(Task task, DateTime now) =>
      !task.isCompleted && _day(task.date).isBefore(_day(now));
}

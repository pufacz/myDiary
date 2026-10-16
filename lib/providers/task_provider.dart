import 'package:flutter/foundation.dart';
import '../models/task.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

class TaskProvider with ChangeNotifier {
  TaskProvider({ReminderScheduler? reminders})
      : _reminders = reminders ?? NotificationService.instance;

  List<Task> _tasks = [];
  final DatabaseService _db = DatabaseService();
  final ReminderScheduler _reminders;

  List<Task> get tasks => _tasks;

  Future<void> loadTasks() async {
    final taskMaps = await _db.getTasks();
    _tasks = taskMaps.map((map) => Task.fromMap(map)).toList();
    notifyListeners();
    // Also covers a restore from backup and reminders lost to an app update.
    await _remind(() => _reminders.rescheduleAll(_tasks));
  }

  // #5 — mutate in-memory list directly; no full DB reload
  Future<void> addTask(Task task) async {
    final id = await _db.insertTask(task.toMap()..remove('id'));
    task.id = id;
    _insertSorted(task);
    notifyListeners();
    await _remind(() => _reminders.schedule(task));
  }

  Future<void> updateTask(Task task) async {
    await _db.updateTask(task.toMap());
    final index = _tasks.indexWhere((t) => t.id == task.id);
    if (index != -1) {
      _tasks[index] = task;
      // Re-sort in case the date changed
      _tasks.sort((a, b) => a.date.compareTo(b.date));
    }
    notifyListeners();
    await _remind(() => _reminders.schedule(task));
  }

  /// Deletes the task and returns it, so that [restoreTask] can undo this.
  Future<Task?> deleteTask(int id) async {
    final index = _tasks.indexWhere((t) => t.id == id);
    final task = index == -1 ? null : _tasks[index];
    await _db.deleteTask(id);
    _tasks.removeWhere((t) => t.id == id);
    notifyListeners();
    await _remind(() => _reminders.cancel(id));
    return task;
  }

  /// Puts back a task removed by [deleteTask], with the same uuid.
  Future<void> restoreTask(Task task) async {
    task.id = null;
    await addTask(task);
  }

  // Insert into the date-ASC sorted list without a full sort pass
  void _insertSorted(Task task) {
    final insertIndex = _tasks.indexWhere((t) => t.date.isAfter(task.date));
    if (insertIndex == -1) {
      _tasks.add(task);
    } else {
      _tasks.insert(insertIndex, task);
    }
  }

  /// A reminder that cannot be scheduled must not fail saving the task.
  Future<void> _remind(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('Could not update task reminders: $e');
    }
  }
}

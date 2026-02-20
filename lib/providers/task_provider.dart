import 'package:flutter/foundation.dart';
import '../models/task.dart';
import '../services/database_service.dart';

class TaskProvider with ChangeNotifier {
  List<Task> _tasks = [];
  final DatabaseService _db = DatabaseService();

  List<Task> get tasks => _tasks;

  Future<void> loadTasks() async {
    final taskMaps = await _db.getTasks();
    _tasks = taskMaps.map((map) => Task.fromMap(map)).toList();
    notifyListeners();
  }

  // #5 — mutate in-memory list directly; no full DB reload
  Future<void> addTask(Task task) async {
    final id = await _db.insertTask(task.toMap());
    task.id = id;
    _insertSorted(task);
    notifyListeners();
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
  }

  Future<void> deleteTask(int id) async {
    await _db.deleteTask(id);
    _tasks.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  Future<void> clearAll() async {
    await _db.deleteAllTasks();
    _tasks = [];
    notifyListeners();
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
}

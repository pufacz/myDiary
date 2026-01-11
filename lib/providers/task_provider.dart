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

  Future<void> addTask(Task task) async {
    await _db.insertTask(task.toMap());
    await loadTasks();
  }

  Future<void> updateTask(Task task) async {
    await _db.updateTask(task.toMap());
    await loadTasks();
  }

  Future<void> deleteTask(int id) async {
    await _db.deleteTask(id);
    await loadTasks();
  }
}

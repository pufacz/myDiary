import 'package:flutter/foundation.dart';
import '../models/note.dart';
import '../services/database_service.dart';

class DiaryProvider with ChangeNotifier {
  List<Note> _notes = [];
  final DatabaseService _db = DatabaseService();

  List<Note> get notes => _notes;

  Future<void> loadNotes() async {
    final noteMaps = await _db.getNotes();
    _notes = noteMaps.map((map) => Note.fromMap(map)).toList();
    notifyListeners();
  }

  Future<void> addNote(Note note) async {
    await _db.insertNote(note.toMap());
    await loadNotes();
  }

  Future<void> updateNote(Note note) async {
    await _db.updateNote(note.toMap());
    await loadNotes();
  }

  Future<void> deleteNote(int id) async {
    await _db.deleteNote(id);
    await loadNotes();
  }
}

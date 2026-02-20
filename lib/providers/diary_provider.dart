import 'package:flutter/foundation.dart';
import '../models/note.dart';
import '../models/note_image.dart';
import '../services/database_service.dart';

class DiaryProvider with ChangeNotifier {
  List<Note> _notes = [];
  final DatabaseService _db = DatabaseService();

  List<Note> get notes => _notes;

  // #6 — computed views for the Memories tab (no extra DB query needed)
  List<Note> get memoriesThisDay {
    final now = DateTime.now();
    return _notes
        .where((n) =>
            n.date.day == now.day &&
            n.date.month == now.month &&
            n.date.year != now.year)
        .toList();
  }

  List<Note> get memoriesThisMonth {
    final now = DateTime.now();
    return _notes
        .where((n) => n.date.month == now.month && n.date.year != now.year)
        .toList();
  }

  Future<void> loadNotes() async {
    final noteMaps = await _db.getNotes();
    final notes = <Note>[];
    for (final map in noteMaps) {
      final note = Note.fromMap(map);
      if (note.id != null) {
        final imageMaps = await _db.getNoteImages(note.id!);
        note.images = imageMaps.map((m) => NoteImage.fromMap(m)).toList();
      }
      notes.add(note);
    }
    _notes = notes;
    notifyListeners();
  }

  // #5 — mutate in-memory list directly; no full DB reload
  Future<void> addNote(Note note) async {
    final id = await _db.insertNote(note.toMap());
    note.id = id;
    await _saveNoteImages(note);
    _insertSorted(note);
    notifyListeners();
  }

  Future<void> updateNote(Note note) async {
    await _db.updateNote(note.toMap());
    await _saveNoteImages(note);
    final index = _notes.indexWhere((n) => n.id == note.id);
    if (index != -1) {
      _notes[index] = note;
      // Re-sort in case the date changed
      _notes.sort((a, b) => b.date.compareTo(a.date));
    }
    notifyListeners();
  }

  Future<void> deleteNote(int id) async {
    await _db.deleteNote(id);
    _notes.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  Future<void> clearAll() async {
    await _db.deleteAllNotes();
    _notes = [];
    notifyListeners();
  }

  // Insert into the date-DESC sorted list without a full sort pass
  void _insertSorted(Note note) {
    final insertIndex = _notes.indexWhere((n) => n.date.isBefore(note.date));
    if (insertIndex == -1) {
      _notes.add(note);
    } else {
      _notes.insert(insertIndex, note);
    }
  }

  Future<void> _saveNoteImages(Note note) async {
    await _db.deleteNoteImages(note.id!);
    for (int i = 0; i < note.images.length; i++) {
      final img = note.images[i];
      img.noteId = note.id!;
      img.sortOrder = i;
      await _db.insertNoteImage(img.toMap());
    }
  }
}

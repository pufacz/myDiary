import 'dart:io';

import 'package:flutter/foundation.dart';
import '../models/note.dart';
import '../models/note_image.dart';
import '../services/database_service.dart';
import '../services/photo_storage.dart';

class DiaryProvider with ChangeNotifier {
  List<Note> _notes = [];
  final DatabaseService _db = DatabaseService();
  final PhotoStorage _photos = PhotoStorage.instance;

  List<Note> get notes => _notes;

  // #6 — computed views for the Memories tab (no extra DB query needed)
  List<Note> get memoriesThisDay {
    final now = DateTime.now();
    return _notes
        .where((n) =>
            n.date.day == now.day &&
            n.date.month == now.month &&
            n.date.year < now.year)
        .toList();
  }

  /// Earlier years, same month — without the entries of [memoriesThisDay].
  List<Note> get memoriesThisMonth {
    final now = DateTime.now();
    return _notes
        .where((n) =>
            n.date.month == now.month &&
            n.date.day != now.day &&
            n.date.year < now.year)
        .toList();
  }

  Future<void> loadNotes() async {
    await _adoptExternalPhotos();
    final imagesByNote = <int, List<NoteImage>>{};
    for (final map in await _db.getAllNoteImages()) {
      final image = NoteImage.fromMap(map);
      imagesByNote.putIfAbsent(image.noteId, () => []).add(image);
    }
    final notes = <Note>[];
    for (final map in await _db.getNotes()) {
      final note = Note.fromMap(map);
      note.images = imagesByNote[note.id] ?? [];
      notes.add(note);
    }
    _notes = notes;
    notifyListeners();
  }

  // #5 — mutate in-memory list directly; no full DB reload
  Future<void> addNote(Note note) async {
    await _save(note);
    _insertSorted(note);
    notifyListeners();
  }

  Future<void> updateNote(Note note) async {
    final index = _notes.indexWhere((n) => n.id == note.id);
    final before = index == -1
        ? <String>{}
        : _notes[index].images.map((img) => img.imagePath).toSet();
    await _save(note);
    if (index != -1) {
      _notes[index] = note;
      // Re-sort in case the date changed
      _notes.sort((a, b) => b.date.compareTo(a.date));
    }
    notifyListeners();
    final after = note.images.map((img) => img.imagePath).toSet();
    for (final removed in before.difference(after)) {
      await _photos.delete(removed);
    }
  }

  Future<void> deleteNote(int id) async {
    final note = await removeNote(id);
    if (note != null) await discardPhotos(note);
  }

  /// Deletes the entry but keeps its photo files, so that [restoreNote] can
  /// undo it. Call [discardPhotos] once the deletion is final.
  Future<Note?> removeNote(int id) async {
    final index = _notes.indexWhere((n) => n.id == id);
    final note = index == -1 ? null : _notes[index];
    await _db.deleteNote(id);
    _notes.removeWhere((n) => n.id == id);
    notifyListeners();
    return note;
  }

  /// Puts back an entry removed by [removeNote], with the same uuid and photos.
  Future<void> restoreNote(Note note) async {
    note.id = null;
    await addNote(note);
  }

  Future<void> discardPhotos(Note note) async {
    for (final image in note.images) {
      await _photos.delete(image.imagePath);
    }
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

  /// Copies freshly picked photos into the photo folder, then writes the note
  /// and its image rows in one transaction.
  Future<void> _save(Note note) async {
    final copied = <NoteImage, String>{};
    try {
      for (final image in note.images) {
        if (PhotoStorage.isStored(image.imagePath)) continue;
        // A legacy row whose file is gone keeps its path and shows a
        // placeholder.
        if (!await File(image.imagePath).exists()) continue;
        copied[image] = await _photos.importFile(image.imagePath);
      }
      for (int i = 0; i < note.images.length; i++) {
        note.images[i].sortOrder = i;
      }
      note.id = await _db.saveNote(
        note.toMap(),
        note.images
            .map((img) =>
                {...img.toMap(), 'imagePath': copied[img] ?? img.imagePath})
            .toList(),
      );
    } catch (_) {
      for (final name in copied.values) {
        await _photos.delete(name);
      }
      rethrow;
    }
    for (final image in note.images) {
      image.noteId = note.id!;
      image.imagePath = copied[image] ?? image.imagePath;
    }
  }

  /// Moves photos that older versions referenced in the picker's cache (or
  /// anywhere else outside the app) into the photo folder. Rows whose file no
  /// longer exists are left as they are.
  Future<void> _adoptExternalPhotos() async {
    for (final row in await _db.getExternalNoteImages()) {
      try {
        final path = row['imagePath'] as String;
        if (!await File(path).exists()) continue;
        final name = await _photos.importFile(path);
        await _db.updateNoteImagePath(row['id'] as int, name);
      } catch (e) {
        debugPrint('Could not adopt photo ${row['imagePath']}: $e');
      }
    }
  }
}

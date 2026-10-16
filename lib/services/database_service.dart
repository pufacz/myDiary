import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static Database? _database;

  /// Opens this file instead of the default database. Tests only.
  @visibleForTesting
  static String? pathOverride;

  factory DatabaseService() {
    return _instance;
  }

  DatabaseService._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  @visibleForTesting
  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  Future<Database> _initDatabase() async {
    String path =
        pathOverride ?? join(await getDatabasesPath(), 'memory_diary.db');
    return await openDatabase(
      path,
      version: 5,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // imagePath is the pre-v3 single photo; unused since note_images exists.
    await db.execute('''
      CREATE TABLE notes(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT,
        title TEXT,
        content TEXT,
        date TEXT,
        imagePath TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE tasks(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT,
        title TEXT,
        date TEXT,
        isCompleted INTEGER,
        priority TEXT,
        reminderAt TEXT
      )
    ''');
    await _createNoteImagesTable(db, 'note_images');
    await _createIndexes(db);
  }

  Future<void> _createNoteImagesTable(Database db, String name) async {
    await db.execute('''
      CREATE TABLE $name(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        noteId INTEGER NOT NULL,
        imagePath TEXT NOT NULL,
        isDefault INTEGER NOT NULL DEFAULT 0,
        sortOrder INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (noteId) REFERENCES notes(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute('CREATE UNIQUE INDEX idx_notes_uuid ON notes(uuid)');
    await db.execute('CREATE UNIQUE INDEX idx_tasks_uuid ON tasks(uuid)');
    await db.execute(
        'CREATE INDEX idx_note_images_noteId ON note_images(noteId)');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // v1 → v2: migration framework established; no schema changes.

    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE note_images(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          noteId INTEGER NOT NULL,
          imagePath TEXT NOT NULL,
          isDefault INTEGER NOT NULL DEFAULT 0,
          sortOrder INTEGER NOT NULL DEFAULT 0,
          FOREIGN KEY (noteId) REFERENCES notes(id)
        )
      ''');
      // Migrate existing single-image notes into note_images
      final notes = await db.rawQuery(
        'SELECT id, imagePath FROM notes WHERE imagePath IS NOT NULL',
      );
      for (final row in notes) {
        await db.insert('note_images', {
          'noteId': row['id'],
          'imagePath': row['imagePath'],
          'isDefault': 1,
          'sortOrder': 0,
        });
      }
    }

    if (oldVersion < 4) {
      await db.execute('ALTER TABLE notes ADD COLUMN uuid TEXT');
      await db.execute('ALTER TABLE tasks ADD COLUMN uuid TEXT');
      await db.execute('UPDATE notes SET uuid = lower(hex(randomblob(16)))');
      await db.execute('UPDATE tasks SET uuid = lower(hex(randomblob(16)))');

      // The old CSV import could store the text "null" (sometimes with a
      // trailing carriage return) as an image path.
      const blank = "trim(imagePath, ' ' || char(13) || char(10)) "
          "IN ('', 'null')";
      await db.execute('DELETE FROM note_images WHERE $blank');

      // Notes imported from JSON/CSV after v3 only carry the legacy cover.
      await db.execute('''
        INSERT INTO note_images(noteId, imagePath, isDefault, sortOrder)
        SELECT id, imagePath, 1, 0 FROM notes
        WHERE imagePath IS NOT NULL AND NOT $blank
          AND id NOT IN (SELECT noteId FROM note_images)
      ''');

      // SQLite cannot alter a foreign key, so rebuild the table to add
      // ON DELETE CASCADE. Rows pointing at a deleted note are dropped.
      await _createNoteImagesTable(db, 'note_images_new');
      await db.execute('''
        INSERT INTO note_images_new(id, noteId, imagePath, isDefault, sortOrder)
        SELECT id, noteId, imagePath, isDefault, sortOrder FROM note_images
        WHERE noteId IN (SELECT id FROM notes)
      ''');
      await db.execute('DROP TABLE note_images');
      await db.execute('ALTER TABLE note_images_new RENAME TO note_images');
      await _createIndexes(db);
    }

    if (oldVersion < 5) {
      // Priorities were stored as Polish display words.
      await db.execute('''
        UPDATE tasks SET priority = CASE trim(priority, ' ' || char(13))
          WHEN 'Ważne' THEN 'high'
          WHEN 'Niskie' THEN 'low'
          ELSE 'medium'
        END
      ''');
      await db.execute('ALTER TABLE tasks ADD COLUMN reminderAt TEXT');
    }
  }

  // Notes CRUD

  /// Inserts or updates [note] and replaces its image rows with [images],
  /// atomically. Returns the note id.
  Future<int> saveNote(
    Map<String, dynamic> note,
    List<Map<String, dynamic>> images,
  ) async {
    final db = await database;
    return await db.transaction((txn) async {
      int? id = note['id'];
      if (id == null) {
        id = await txn.insert('notes', note);
      } else {
        // The uuid is a row's identity; an update never changes it.
        await txn.update('notes', {...note}..remove('uuid'),
            where: 'id = ?', whereArgs: [id]);
        await txn.delete('note_images', where: 'noteId = ?', whereArgs: [id]);
      }
      for (final image in images) {
        await txn.insert('note_images', {...image, 'noteId': id}..remove('id'));
      }
      return id;
    });
  }

  Future<void> deleteNote(int id) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('note_images', where: 'noteId = ?', whereArgs: [id]);
      await txn.delete('notes', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<List<Map<String, dynamic>>> getNotes() async {
    final db = await database;
    return await db.query('notes', orderBy: 'date DESC');
  }

  // note_images

  /// Every image row, grouped by note and in display order.
  Future<List<Map<String, dynamic>>> getAllNoteImages() async {
    final db = await database;
    return await db.query('note_images', orderBy: 'noteId ASC, sortOrder ASC');
  }

  /// Image rows that still point outside the app's photo folder.
  Future<List<Map<String, dynamic>>> getExternalNoteImages() async {
    final db = await database;
    return await db.query('note_images', where: "imagePath LIKE '/%'");
  }

  Future<void> updateNoteImagePath(int id, String imagePath) async {
    final db = await database;
    await db.update(
      'note_images',
      {'imagePath': imagePath},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Tasks CRUD
  Future<int> insertTask(Map<String, dynamic> task) async {
    final db = await database;
    return await db.insert('tasks', task);
  }

  Future<int> updateTask(Map<String, dynamic> task) async {
    final db = await database;
    return await db.update(
      'tasks',
      {...task}..remove('uuid'),
      where: 'id = ?',
      whereArgs: [task['id']],
    );
  }

  Future<int> deleteTask(int id) async {
    final db = await database;
    return await db.delete(
      'tasks',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, dynamic>>> getTasks() async {
    final db = await database;
    return await db.query('tasks', orderBy: 'date ASC');
  }
}

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static Database? _database;

  factory DatabaseService() {
    return _instance;
  }

  DatabaseService._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'memory_diary.db');
    return await openDatabase(
      path,
      version: 3,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE notes(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT,
        content TEXT,
        date TEXT,
        imagePath TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE tasks(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT,
        date TEXT,
        isCompleted INTEGER,
        priority TEXT
      )
    ''');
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
  }

  // Notes CRUD
  Future<int> insertNote(Map<String, dynamic> note) async {
    final db = await database;
    return await db.insert('notes', note);
  }

  Future<int> updateNote(Map<String, dynamic> note) async {
    final db = await database;
    return await db.update(
      'notes',
      note,
      where: 'id = ?',
      whereArgs: [note['id']],
    );
  }

  Future<int> deleteNote(int id) async {
    final db = await database;
    await deleteNoteImages(id);
    return await db.delete(
      'notes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, dynamic>>> getNotes() async {
    final db = await database;
    return await db.query('notes', orderBy: 'date DESC');
  }

  // note_images CRUD
  Future<int> insertNoteImage(Map<String, dynamic> image) async {
    final db = await database;
    return await db.insert('note_images', image);
  }

  Future<int> deleteNoteImage(int id) async {
    final db = await database;
    return await db.delete('note_images', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getNoteImages(int noteId) async {
    final db = await database;
    return await db.query(
      'note_images',
      where: 'noteId = ?',
      whereArgs: [noteId],
      orderBy: 'sortOrder ASC',
    );
  }

  Future<void> setDefaultImage(int noteId, int imageId) async {
    final db = await database;
    await db.update(
      'note_images',
      {'isDefault': 0},
      where: 'noteId = ?',
      whereArgs: [noteId],
    );
    await db.update(
      'note_images',
      {'isDefault': 1},
      where: 'id = ?',
      whereArgs: [imageId],
    );
  }

  Future<void> deleteNoteImages(int noteId) async {
    final db = await database;
    await db.delete('note_images', where: 'noteId = ?', whereArgs: [noteId]);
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
      task,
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

  Future<void> deleteAllNotes() async {
    final db = await database;
    await db.delete('note_images');
    await db.delete('notes');
  }

  Future<void> deleteAllTasks() async {
    final db = await database;
    await db.delete('tasks');
  }
}

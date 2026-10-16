import 'package:flutter_test/flutter_test.dart';
import 'package:memory_diary/services/database_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'test_env.dart';

const _notesV1 = '''
  CREATE TABLE notes(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    title TEXT, content TEXT, date TEXT, imagePath TEXT)''';
const _tasksV1 = '''
  CREATE TABLE tasks(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    title TEXT, date TEXT, isCompleted INTEGER, priority TEXT)''';
const _noteImagesV3 = '''
  CREATE TABLE note_images(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    noteId INTEGER NOT NULL,
    imagePath TEXT NOT NULL,
    isDefault INTEGER NOT NULL DEFAULT 0,
    sortOrder INTEGER NOT NULL DEFAULT 0,
    FOREIGN KEY (noteId) REFERENCES notes(id))''';

void main() {
  final env = TestEnv();
  setUp(env.setUp);
  tearDown(env.tearDown);

  Future<void> createOldDatabase(
      int version, Future<void> Function(Database db) fill) async {
    final db = await databaseFactory.openDatabase(
      env.dbPath,
      options: OpenDatabaseOptions(
        version: version,
        onCreate: (db, _) async {
          await db.execute(_notesV1);
          await db.execute(_tasksV1);
          if (version >= 3) await db.execute(_noteImagesV3);
          await fill(db);
        },
      ),
    );
    await db.close();
  }

  test('a new database has the current schema', () async {
    final db = await DatabaseService().database;
    expect(await db.getVersion(), 5);
    final id = await DatabaseService().saveNote(
      {'uuid': 'n1', 'title': 't', 'content': 'c', 'date': '2024-01-01'},
      [
        {'imagePath': 'a.jpg', 'isDefault': 1, 'sortOrder': 0}
      ],
    );
    expect(await DatabaseService().getAllNoteImages(), hasLength(1));
    // ON DELETE CASCADE is in effect.
    await db.delete('notes', where: 'id = ?', whereArgs: [id]);
    expect(await DatabaseService().getAllNoteImages(), isEmpty);
  });

  test('v1 upgrades: photos move to note_images, every row gets a uuid',
      () async {
    await createOldDatabase(1, (db) async {
      await db.insert('notes', {
        'title': 'With photo',
        'content': 'c',
        'date': '2023-05-01T00:00:00.000',
        'imagePath': '/cache/a.jpg',
      });
      await db.insert('notes', {
        'title': 'No photo',
        'content': 'c',
        'date': '2023-05-02T00:00:00.000',
      });
      await db.insert('tasks', {
        'title': 'Task',
        'date': '2023-05-03T00:00:00.000',
        'isCompleted': 0,
        'priority': 'Ważne',
      });
    });

    final service = DatabaseService();
    final notes = await service.getNotes();
    expect(notes, hasLength(2));
    final uuids = notes.map((n) => n['uuid'] as String).toSet();
    expect(uuids, hasLength(2));
    expect(uuids.every((u) => u.length == 32), isTrue);

    final images = await service.getAllNoteImages();
    expect(images, hasLength(1));
    expect(images.single['imagePath'], '/cache/a.jpg');
    expect(images.single['isDefault'], 1);
    expect(
      images.single['noteId'],
      notes.firstWhere((n) => n['title'] == 'With photo')['id'],
    );

    final tasks = await service.getTasks();
    expect(tasks.single['uuid'], hasLength(32));
    expect(tasks.single['title'], 'Task');
    expect(tasks.single['priority'], 'high');
    expect(tasks.single['reminderAt'], isNull);
  });

  test('v3 upgrades: repairs image rows and adds the cascade', () async {
    await createOldDatabase(3, (db) async {
      // 1: normal note with two image rows.
      await db.insert('notes',
          {'title': 'A', 'content': 'c', 'date': '2023-01-01', 'imagePath': '/c/a1.jpg'});
      await db.insert('note_images',
          {'noteId': 1, 'imagePath': '/c/a1.jpg', 'isDefault': 1, 'sortOrder': 0});
      await db.insert('note_images',
          {'noteId': 1, 'imagePath': '/c/a2.jpg', 'isDefault': 0, 'sortOrder': 1});
      // 2: imported after v3 — legacy cover only, no image row.
      await db.insert('notes',
          {'title': 'B', 'content': 'c', 'date': '2023-01-02', 'imagePath': '/c/b.jpg'});
      // 3: the CSV import bug stored the text "null" plus a carriage return.
      await db.insert('notes',
          {'title': 'C', 'content': 'c', 'date': '2023-01-03', 'imagePath': 'null\r'});
      await db.insert('note_images',
          {'noteId': 3, 'imagePath': 'null\r', 'isDefault': 1, 'sortOrder': 0});
      // An image row whose note no longer exists.
      await db.insert('note_images',
          {'noteId': 99, 'imagePath': '/c/orphan.jpg', 'isDefault': 1, 'sortOrder': 0});
    });

    final service = DatabaseService();
    final images = await service.getAllNoteImages();
    expect(
      images.map((i) => '${i['noteId']}:${i['imagePath']}').toList(),
      ['1:/c/a1.jpg', '1:/c/a2.jpg', '2:/c/b.jpg'],
    );

    final db = await service.database;
    await db.delete('notes', where: 'id = ?', whereArgs: [1]);
    expect(
      (await service.getAllNoteImages()).map((i) => i['noteId']).toList(),
      [2],
    );
  });

  test('saving a note replaces its images and keeps its uuid', () async {
    final service = DatabaseService();
    final id = await service.saveNote(
      {'uuid': 'original', 'title': 't', 'content': 'c', 'date': '2024-01-01'},
      [
        {'imagePath': 'a.jpg', 'isDefault': 1, 'sortOrder': 0},
        {'imagePath': 'b.jpg', 'isDefault': 0, 'sortOrder': 1},
      ],
    );
    await service.saveNote(
      {'id': id, 'uuid': 'changed', 'title': 't2', 'content': 'c', 'date': '2024-01-01'},
      [
        {'imagePath': 'b.jpg', 'isDefault': 1, 'sortOrder': 0},
      ],
    );
    final note = (await service.getNotes()).single;
    expect(note['title'], 't2');
    expect(note['uuid'], 'original');
    final images = await service.getAllNoteImages();
    expect(images.single['imagePath'], 'b.jpg');
    expect(images.single['noteId'], id);
  });

  test('v4 upgrades: priorities become keys, tasks get a reminder column',
      () async {
    await createOldDatabase(3, (db) async {
      for (final p in ['Ważne', 'Średnie', 'Niskie', 'Niskie\r', 'odd']) {
        await db.insert('tasks', {
          'title': p,
          'date': '2026-01-01',
          'isCompleted': 0,
          'priority': p,
        });
      }
    });

    final tasks = await DatabaseService().getTasks();
    expect(tasks.map((t) => t['priority']),
        ['high', 'medium', 'low', 'low', 'medium']);
    expect(tasks.every((t) => t.containsKey('reminderAt')), isTrue);
  });
}

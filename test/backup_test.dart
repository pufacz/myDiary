import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memory_diary/models/note.dart';
import 'package:memory_diary/models/note_image.dart';
import 'package:memory_diary/models/task.dart';
import 'package:memory_diary/providers/diary_provider.dart';
import 'package:memory_diary/providers/task_provider.dart';
import 'package:memory_diary/services/backup_service.dart';
import 'package:memory_diary/services/database_service.dart';
import 'package:memory_diary/services/photo_storage.dart';
import 'package:path/path.dart' as p;

import 'test_env.dart';

void main() {
  final env = TestEnv();
  setUp(env.setUp);
  tearDown(env.tearDown);

  final backup = BackupService();

  /// Everything a restore must bring back, in a comparable form.
  Future<Map<String, dynamic>> snapshot() async {
    final diary = DiaryProvider();
    await diary.loadNotes();
    final tasks = TaskProvider();
    await tasks.loadTasks();
    return {
      'notes': [
        for (final n in diary.notes)
          {
            'uuid': n.uuid,
            'title': n.title,
            'content': n.content,
            'date': n.date.toIso8601String(),
            'images': [
              for (final img in n.images)
                {
                  'isDefault': img.isDefault,
                  'bytes': await PhotoStorage.instance
                      .fileFor(img.imagePath)
                      .readAsBytes(),
                }
            ],
          }
      ],
      'tasks': [
        for (final t in tasks.tasks)
          {
            'uuid': t.uuid,
            'title': t.title,
            'date': t.date.toIso8601String(),
            'isCompleted': t.isCompleted,
            'priority': t.priority,
            'reminderAt': t.reminderAt?.toIso8601String(),
          }
      ],
    };
  }

  Future<void> fillDiary() async {
    final diary = DiaryProvider();
    await diary.addNote(Note(
      title: 'Wakacje',
      content: 'Zażółć gęślą jaźń',
      date: DateTime(2024, 7, 1, 9, 30),
      images: [
        NoteImage(
            noteId: 0, imagePath: await env.pickedPhoto('1.jpg', [1, 1, 1])),
        NoteImage(
            noteId: 0,
            imagePath: await env.pickedPhoto('2.png', [2, 2]),
            isDefault: true),
        NoteImage(noteId: 0, imagePath: await env.pickedPhoto('3.jpg', [3])),
      ],
    ));
    await diary.addNote(Note(
      title: 'No photos',
      content: 'Plain entry',
      date: DateTime(2025, 1, 15),
    ));
    final tasks = TaskProvider();
    await tasks.addTask(Task(
        title: 'Dentist',
        date: DateTime(2026, 11, 1),
        isCompleted: false,
        priority: TaskPriority.high,
        reminderAt: DateTime(2026, 11, 1, 8, 30)));
    await tasks.addTask(Task(
        title: 'Done thing',
        date: DateTime(2026, 10, 1),
        isCompleted: true,
        priority: TaskPriority.low));
  }

  Future<File> writeZip(String name, Map<String, List<int>> files) async {
    final archive = Archive();
    files.forEach((path, bytes) => archive.addFile(ArchiveFile.bytes(path, bytes)));
    final file = File(p.join(env.root.path, name));
    await file.writeAsBytes(ZipEncoder().encode(archive));
    return file;
  }

  test('export, wipe, restore brings back identical data', () async {
    await fillDiary();
    final before = await snapshot();
    final photosBefore = env.storedPhotoNames();

    final created = await backup.createBackup(workDir: env.root);
    expect(created.notes, 2);
    expect(created.tasks, 2);
    expect(created.photos, 3);
    expect(created.missingPhotos, 0);
    expect(p.basename(created.file.path), matches(r'^memory-diary-\d{4}-\d\d-\d\d\.zip$'));

    // Change the diary so the restore has something to undo.
    final diary = DiaryProvider();
    await diary.loadNotes();
    await diary.deleteNote(diary.notes.first.id!);
    await diary.deleteNote(diary.notes.first.id!);
    await diary.addNote(Note(
      title: 'Written after the backup',
      content: 'x',
      date: DateTime(2026, 1, 1),
      images: [
        NoteImage(noteId: 0, imagePath: await env.pickedPhoto('new.jpg', [7]))
      ],
    ));
    await TaskProvider().addTask(Task(
        title: 'Later task',
        date: DateTime(2027),
        isCompleted: false,
        priority: TaskPriority.medium));

    final contents = await backup.readBackup(created.file.path);
    expect(contents.isArchive, isTrue);
    expect(contents.exportedAt, isNotNull);
    expect(contents.notes, hasLength(2));
    expect(contents.tasks, hasLength(2));
    expect(contents.photos, 3);
    expect(contents.missingPhotos, 0);
    expect(contents.skippedRows, 0);

    final result = await backup.restore(contents, ImportMode.replace);
    expect(result.notesAdded, 2);
    expect(result.tasksAdded, 2);

    expect(await snapshot(), before);
    // Exactly the restored photos remain, under fresh names.
    expect(env.storedPhotoNames(), hasLength(3));
    expect(env.storedPhotoNames().toSet().intersection(photosBefore.toSet()),
        isEmpty);
  });

  test('merging the same backup twice adds nothing the second time', () async {
    await fillDiary();
    final created = await backup.createBackup(workDir: env.root);
    final before = await snapshot();

    // Lose one entry, then merge the backup back in.
    final diary = DiaryProvider();
    await diary.loadNotes();
    await diary.deleteNote(
        diary.notes.firstWhere((n) => n.title == 'Wakacje').id!);

    final contents = await backup.readBackup(created.file.path);
    final first = await backup.restore(contents, ImportMode.merge);
    expect(first.notesAdded, 1);
    expect(first.tasksAdded, 0);
    expect(first.alreadyPresent, 3);
    expect(await snapshot(), before);

    final second = await backup.restore(contents, ImportMode.merge);
    expect(second.notesAdded, 0);
    expect(second.tasksAdded, 0);
    expect(second.alreadyPresent, 4);
    expect(await snapshot(), before);
    expect(env.storedPhotoNames(), hasLength(3));
  });

  test('a photo missing at export is reported and restored as a gap',
      () async {
    await fillDiary();
    final lost = env.storedPhotoNames().first;
    await File(p.join(env.photoDir.path, lost)).delete();

    final created = await backup.createBackup(workDir: env.root);
    expect(created.photos, 2);
    expect(created.missingPhotos, 1);

    final contents = await backup.readBackup(created.file.path);
    expect(contents.photos, 2);
    expect(contents.missingPhotos, 1);

    await backup.restore(contents, ImportMode.replace);
    final diary = DiaryProvider();
    await diary.loadNotes();
    final images = diary.notes.firstWhere((n) => n.title == 'Wakacje').images;
    // The row is kept so the entry shows a placeholder.
    expect(images, hasLength(3));
    expect(env.storedPhotoNames(), hasLength(2));
  });

  test('files that are not backups are rejected and nothing changes',
      () async {
    await fillDiary();
    final before = await snapshot();

    Future<void> expectRejected(File file, BackupError error) async {
      await expectLater(
        backup.readBackup(file.path),
        throwsA(isA<BackupException>().having((e) => e.error, 'error', error)),
      );
    }

    final text = File(p.join(env.root.path, 'notes.txt'));
    await text.writeAsString('just some text');
    await expectRejected(text, BackupError.notABackup);

    final binary = File(p.join(env.root.path, 'photo.jpg'));
    await binary.writeAsBytes([0xFF, 0xD8, 0xFF, 0xE0, 0x80, 0x81]);
    await expectRejected(binary, BackupError.notABackup);

    final truncated = File(p.join(env.root.path, 'truncated.zip'));
    await truncated.writeAsBytes([0x50, 0x4B, 0x03, 0x04, 0, 0, 0]);
    await expectRejected(truncated, BackupError.notABackup);

    await expectRejected(
      await writeZip('other.zip', {'readme.txt': utf8.encode('hello')}),
      BackupError.notABackup,
    );

    // Valid JSON, but neither notes nor tasks: the old import wiped the diary
    // on this.
    await expectRejected(
      await writeZip('empty.zip', {'backup.json': utf8.encode('{}')}),
      BackupError.notABackup,
    );
    final emptyJson = File(p.join(env.root.path, 'empty.json'));
    await emptyJson.writeAsString('{}');
    await expectRejected(emptyJson, BackupError.notABackup);

    await expectRejected(
      await writeZip('future.zip', {
        'backup.json': utf8.encode(jsonEncode({
          'schemaVersion': BackupService.schemaVersion + 1,
          'notes': [],
          'tasks': [],
        }))
      }),
      BackupError.newerVersion,
    );

    expect(await snapshot(), before);
  });

  test('unreadable rows are counted, not imported', () async {
    final zip = await writeZip('partial.zip', {
      'backup.json': utf8.encode(jsonEncode({
        'schemaVersion': 1,
        'exportedAt': '2026-10-01T12:00:00.000Z',
        'notes': [
          {
            'uuid': 'a',
            'title': 'Good',
            'content': 'c',
            'date': '2024-01-01T00:00:00.000',
            'images': [
              {'file': 'in.jpg', 'isDefault': true, 'sortOrder': 0},
              {'file': 'not-in-archive.jpg', 'isDefault': false, 'sortOrder': 1},
            ],
          },
          {'uuid': 'a', 'title': 'Duplicate id', 'content': 'c', 'date': '2024-01-01'},
          {'uuid': 'b', 'title': 'Bad date', 'content': 'c', 'date': 'yesterday'},
          {'uuid': 'c', 'title': '', 'content': 'c', 'date': '2024-01-01'},
          'not a map',
        ],
        'tasks': [
          {'uuid': 't', 'title': 'Task', 'date': '2024-01-01', 'isCompleted': true, 'priority': 'Urgent'},
          {'title': 'No id', 'date': '2024-01-01', 'isCompleted': false, 'priority': 'Ważne'},
        ],
      })),
      'photos/in.jpg': [5, 5],
    });

    final contents = await backup.readBackup(zip.path);
    expect(contents.notes.single.title, 'Good');
    expect(contents.tasks.single.priority, TaskPriority.medium);
    expect(contents.tasks.single.isCompleted, isTrue);
    expect(contents.skippedRows, 5);
    expect(contents.photos, 1);
    expect(contents.missingPhotos, 1);

    await backup.restore(contents, ImportMode.replace);
    final diary = DiaryProvider();
    await diary.loadNotes();
    final note = diary.notes.single;
    expect(note.uuid, 'a');
    expect(note.images, hasLength(2));
    expect(
        await PhotoStorage.instance
            .fileFor(note.coverImage!.imagePath)
            .readAsBytes(),
        [5, 5]);
  });

  test('a restore that fails leaves the diary and photo folder as they were',
      () async {
    await fillDiary();
    final created = await backup.createBackup(workDir: env.root);
    final contents = await backup.readBackup(created.file.path);
    final before = await snapshot();
    final photosBefore = env.storedPhotoNames();

    // Between the confirmation and the restore the archive is swapped for one
    // holding only the first photo, so extraction fails part-way through.
    final images =
        contents.notes.firstWhere((n) => n.title == 'Wakacje').images;
    final original = ZipDecoder().decodeBytes(await created.file.readAsBytes());
    await writeZip(p.basename(created.file.path), {
      'backup.json': original.find('backup.json')!.content,
      'photos/${images.first.imagePath}':
          original.find('photos/${images.first.imagePath}')!.content,
    });

    await expectLater(
        backup.restore(contents, ImportMode.replace), throwsStateError);
    expect(await snapshot(), before);
    expect(env.storedPhotoNames(), photosBefore);
  });

  test('the old JSON backup can still be read and merged', () async {
    final photo = await env.pickedPhoto('legacy.jpg', [4, 2]);
    final json = File(p.join(env.root.path, BackupService.legacyFileName));
    await json.writeAsString(jsonEncode({
      'notes': [
        {
          'id': 1,
          'title': 'Old entry',
          'content': 'from v2',
          'date': '2023-03-03T00:00:00.000',
          'imagePath': photo,
        },
        {
          'id': 2,
          'title': 'Lost photo',
          'content': 'c',
          'date': '2023-03-04T00:00:00.000',
          'imagePath': '/gone/x.jpg',
        },
        {
          'id': 3,
          'title': 'No photo',
          'content': 'c',
          'date': '2023-03-05T00:00:00.000',
          'imagePath': null,
        },
      ],
      'tasks': [
        {
          'id': 1,
          'title': 'Old task',
          'date': '2023-04-01T00:00:00.000',
          'isCompleted': 1,
          'priority': 'Niskie',
        },
      ],
    }));

    final contents = await backup.readBackup(json.path);
    expect(contents.isArchive, isFalse);
    expect(contents.notes, hasLength(3));
    expect(contents.tasks, hasLength(1));
    expect(contents.photos, 1);
    expect(contents.missingPhotos, 1);

    final first = await backup.restore(contents, ImportMode.merge);
    expect(first.notesAdded, 3);
    expect(first.tasksAdded, 1);

    final diary = DiaryProvider();
    await diary.loadNotes();
    final old = diary.notes.firstWhere((n) => n.title == 'Old entry');
    expect(PhotoStorage.isStored(old.coverImage!.imagePath), isTrue);
    expect(
        await PhotoStorage.instance
            .fileFor(old.coverImage!.imagePath)
            .readAsBytes(),
        [4, 2]);
    expect(diary.notes.firstWhere((n) => n.title == 'No photo').images, isEmpty);
    final tasks = await DatabaseService().getTasks();
    expect(tasks.single['isCompleted'], 1);
    expect(tasks.single['priority'], 'low');

    // The JSON has no ids, so a second merge matches on content.
    final second = await backup.restore(contents, ImportMode.merge);
    expect(second.notesAdded, 0);
    expect(second.tasksAdded, 0);
    expect(second.alreadyPresent, 4);
    expect((await DatabaseService().getNotes()), hasLength(3));
  });

  test('a version 1 archive with Polish priorities still restores', () async {
    final zip = await writeZip('v1.zip', {
      'backup.json': utf8.encode(jsonEncode({
        'schemaVersion': 1,
        'exportedAt': '2026-10-01T12:00:00.000Z',
        'notes': [],
        'tasks': [
          {'uuid': 'a', 'title': 'A', 'date': '2026-01-01', 'isCompleted': false, 'priority': 'Ważne'},
          {'uuid': 'b', 'title': 'B', 'date': '2026-01-02', 'isCompleted': false, 'priority': 'Średnie'},
          {'uuid': 'c', 'title': 'C', 'date': '2026-01-03', 'isCompleted': true, 'priority': 'Niskie'},
        ],
      })),
    });
    final contents = await backup.readBackup(zip.path);
    expect(contents.tasks.map((t) => t.priority),
        [TaskPriority.high, TaskPriority.medium, TaskPriority.low]);
    expect(contents.tasks.every((t) => t.reminderAt == null), isTrue);

    await backup.restore(contents, ImportMode.replace);
    final rows = await DatabaseService().getTasks();
    expect(rows.map((r) => r['priority']), ['high', 'medium', 'low']);
  });
}

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/note.dart';
import '../models/note_image.dart';
import '../models/task.dart';
import 'database_service.dart';
import 'photo_storage.dart';

enum ImportMode { replace, merge }

enum BackupError {
  /// The file is not a diary backup, or is damaged.
  notABackup,

  /// The backup was written by a newer version of the app.
  newerVersion,
}

class BackupException implements Exception {
  final BackupError error;
  const BackupException(this.error);

  @override
  String toString() => 'BackupException(${error.name})';
}

/// A backup archive written by [BackupService.createBackup].
class BackupFile {
  final File file;
  final int notes;
  final int tasks;
  final int photos;

  /// Photos referenced by a note whose file could not be found.
  final int missingPhotos;

  const BackupFile({
    required this.file,
    required this.notes,
    required this.tasks,
    required this.photos,
    required this.missingPhotos,
  });
}

/// A backup that has been read and validated but not applied yet.
class BackupContents {
  final String path;

  /// False for the photo-less JSON file written by older app versions.
  final bool isArchive;
  final DateTime? exportedAt;

  /// Image paths are names inside the archive (or, for a legacy JSON file,
  /// whatever path it recorded).
  final List<Note> notes;
  final List<Task> tasks;
  final int photos;
  final int missingPhotos;

  /// Entries and tasks that could not be read and will not be imported.
  final int skippedRows;

  final Set<String> _archivePhotos;

  const BackupContents._({
    required this.path,
    required this.isArchive,
    required this.exportedAt,
    required this.notes,
    required this.tasks,
    required this.photos,
    required this.missingPhotos,
    required this.skippedRows,
    required Set<String> archivePhotos,
  }) : _archivePhotos = archivePhotos;
}

class RestoreResult {
  final int notesAdded;
  final int tasksAdded;

  /// Merge only: items left out because the diary already has them.
  final int alreadyPresent;

  const RestoreResult({
    required this.notesAdded,
    required this.tasksAdded,
    required this.alreadyPresent,
  });
}

/// Writes and restores the single-file backup: a ZIP holding `backup.json`
/// and a `photos/` folder.
class BackupService {
  /// 2: task priorities are `high | medium | low` and tasks carry
  /// `reminderAt`. Version 1 files (Polish priority words) still read fine.
  static const schemaVersion = 2;
  static const legacyFileName = 'memory_diary_backup.json';
  static const _manifestName = 'backup.json';
  static const _photoPrefix = 'photos/';
  static const _maxLegacyJsonBytes = 50 * 1024 * 1024;

  final DatabaseService _db = DatabaseService();
  final PhotoStorage _photos = PhotoStorage.instance;

  // ── Export ──────────────────────────────────────────────────────────────────

  /// Builds the archive in [workDir] (the temp folder by default).
  Future<BackupFile> createBackup({Directory? workDir}) async {
    final dir = workDir ?? await getTemporaryDirectory();
    final now = DateTime.now();
    final zipPath = p.join(dir.path, 'memory-diary-${_dateStamp(now)}.zip');

    final imagesByNote = <int, List<Map<String, dynamic>>>{};
    for (final row in await _db.getAllNoteImages()) {
      imagesByNote.putIfAbsent(row['noteId'] as int, () => []).add(row);
    }

    final photos = <(String, String)>[]; // (source path, name in archive)
    final usedNames = <String>{};
    int missingPhotos = 0;

    final notes = <Map<String, dynamic>>[];
    for (final row in await _db.getNotes()) {
      final images = <Map<String, dynamic>>[];
      for (final image in imagesByNote[row['id']] ?? const []) {
        final file = _photos.fileFor(image['imagePath'] as String);
        var name = p.basename(file.path);
        if (await file.exists()) {
          while (!usedNames.add(name)) {
            name = _photos.newFileName(name);
          }
          photos.add((file.path, name));
        } else {
          missingPhotos++;
        }
        images.add({
          'file': name,
          'isDefault': image['isDefault'] == 1,
          'sortOrder': image['sortOrder'],
        });
      }
      notes.add({
        'uuid': row['uuid'],
        'title': row['title'],
        'content': row['content'],
        'date': row['date'],
        'images': images,
      });
    }

    final tasks = [
      for (final row in await _db.getTasks())
        {
          'uuid': row['uuid'],
          'title': row['title'],
          'date': row['date'],
          'isCompleted': row['isCompleted'] == 1,
          'priority': row['priority'],
          'reminderAt': row['reminderAt'],
        }
    ];

    final manifest = jsonEncode({
      'schemaVersion': schemaVersion,
      'exportedAt': now.toUtc().toIso8601String(),
      'notes': notes,
      'tasks': tasks,
    });

    await compute(_writeArchive, (zipPath, manifest, photos));

    return BackupFile(
      file: File(zipPath),
      notes: notes.length,
      tasks: tasks.length,
      photos: photos.length,
      missingPhotos: missingPhotos,
    );
  }

  // ── Import ──────────────────────────────────────────────────────────────────

  /// The JSON backup older versions wrote into the app's private folder, if
  /// one is still there.
  Future<File?> findLegacyBackup() async {
    final docs = await getApplicationDocumentsDirectory();
    final file = File(p.join(docs.path, legacyFileName));
    return await file.exists() ? file : null;
  }

  /// Reads and validates the backup at [path] without touching the diary.
  ///
  /// Throws [BackupException] if the file cannot be used.
  Future<BackupContents> readBackup(String path) async {
    final file = File(path);
    final head = <int>[];
    await for (final chunk in file.openRead(0, 2)) {
      head.addAll(chunk);
    }
    final isArchive = head.length == 2 && head[0] == 0x50 && head[1] == 0x4B;

    String? manifest;
    var archivePhotos = <String>{};
    Object? decoded;
    try {
      if (isArchive) {
        final index = await compute(_readArchiveIndex, path);
        manifest = index.$1;
        archivePhotos = index.$2.toSet();
      } else {
        // A legacy JSON backup is text only; anything this large is some
        // other file picked by mistake.
        if (await file.length() > _maxLegacyJsonBytes) {
          throw const BackupException(BackupError.notABackup);
        }
        manifest = await file.readAsString();
      }
      if (manifest == null) throw const BackupException(BackupError.notABackup);
      decoded = jsonDecode(manifest);
    } on FormatException {
      throw const BackupException(BackupError.notABackup);
    } on FileSystemException {
      // Not valid UTF-8.
      throw const BackupException(BackupError.notABackup);
    }

    if (decoded is! Map<String, dynamic>) {
      throw const BackupException(BackupError.notABackup);
    }
    final version = decoded['schemaVersion'];
    final rawNotes = decoded['notes'];
    final rawTasks = decoded['tasks'];
    if (isArchive) {
      if (version is! int || rawNotes is! List || rawTasks is! List) {
        throw const BackupException(BackupError.notABackup);
      }
      if (version > schemaVersion) {
        throw const BackupException(BackupError.newerVersion);
      }
    } else if (rawNotes is! List && rawTasks is! List) {
      throw const BackupException(BackupError.notABackup);
    }

    int skipped = 0;
    int missingPhotos = 0;
    final seen = <String>{};

    final notes = <Note>[];
    for (final raw in rawNotes is List ? rawNotes : const []) {
      final note = _parseNote(raw, isArchive);
      if (note == null || !seen.add(note.uuid)) {
        skipped++;
        continue;
      }
      if (isArchive) {
        // An image entry that could not be read counts as a missing photo.
        final declared = (raw as Map)['images'];
        if (declared is List) {
          missingPhotos += declared.length - note.images.length;
        }
      }
      notes.add(note);
    }

    final tasks = <Task>[];
    for (final raw in rawTasks is List ? rawTasks : const []) {
      final task = _parseTask(raw, isArchive);
      if (task == null || !seen.add(task.uuid)) {
        skipped++;
        continue;
      }
      tasks.add(task);
    }

    int photos = 0;
    for (final note in notes) {
      for (final image in note.images) {
        final available = isArchive
            ? archivePhotos.contains(image.imagePath)
            : await _legacyPhotoExists(image.imagePath);
        available ? photos++ : missingPhotos++;
      }
    }

    final exportedAt = decoded['exportedAt'];
    return BackupContents._(
      path: path,
      isArchive: isArchive,
      exportedAt: exportedAt is String
          ? DateTime.tryParse(exportedAt)?.toLocal()
          : (isArchive ? null : await file.lastModified()),
      notes: notes,
      tasks: tasks,
      photos: photos,
      missingPhotos: missingPhotos,
      skippedRows: skipped,
      archivePhotos: archivePhotos,
    );
  }

  /// Applies [backup] to the diary.
  ///
  /// Photos are copied first and the database is changed in one transaction,
  /// so a failure at any point leaves the diary as it was. Callers must reload
  /// the providers afterwards.
  Future<RestoreResult> restore(BackupContents backup, ImportMode mode) async {
    final db = await _db.database;

    var notes = backup.notes;
    var tasks = backup.tasks;
    if (mode == ImportMode.merge) {
      final noteRows = await db.query('notes');
      final taskRows = await db.query('tasks');
      // An archive carries stable ids; the legacy JSON does not, so its rows
      // are matched on what they say.
      final existingNotes = {
        for (final row in noteRows)
          backup.isArchive ? row['uuid'] : _noteKey(Note.fromMap(row))
      };
      final existingTasks = {
        for (final row in taskRows)
          backup.isArchive ? row['uuid'] : _taskKey(Task.fromMap(row))
      };
      notes = notes
          .where((n) => !existingNotes
              .contains(backup.isArchive ? n.uuid : _noteKey(n)))
          .toList();
      tasks = tasks
          .where((t) => !existingTasks
              .contains(backup.isArchive ? t.uuid : _taskKey(t)))
          .toList();
    }
    final alreadyPresent = backup.notes.length -
        notes.length +
        backup.tasks.length -
        tasks.length;

    // Every restored photo gets a fresh file name, so nothing that exists is
    // overwritten and a failed restore can be undone by deleting [created].
    final created = <String>[];
    final storedPath = <NoteImage, String>{};
    try {
      final toExtract = <(String, String)>[]; // (name in archive, target path)
      for (final note in notes) {
        for (final image in note.images) {
          final path = image.imagePath;
          if (backup.isArchive) {
            final name = _photos.newFileName(path);
            storedPath[image] = name;
            if (backup._archivePhotos.contains(path)) {
              created.add(name);
              toExtract.add((path, _photos.fileFor(name).path));
            }
          } else if (await _legacyPhotoExists(path)) {
            final name = await _photos.importFile(path);
            created.add(name);
            storedPath[image] = name;
          } else {
            storedPath[image] = path;
          }
        }
      }
      if (toExtract.isNotEmpty) {
        await compute(_extractPhotos, (backup.path, toExtract));
      }

      final replaced = <String>[];
      if (mode == ImportMode.replace) {
        for (final row in await db.query('note_images')) {
          replaced.add(row['imagePath'] as String);
        }
      }

      await db.transaction((txn) async {
        if (mode == ImportMode.replace) {
          await txn.delete('note_images');
          await txn.delete('notes');
          await txn.delete('tasks');
        }
        for (final note in notes) {
          final noteId = await txn.insert('notes', note.toMap()..remove('id'));
          for (int i = 0; i < note.images.length; i++) {
            final image = note.images[i];
            await txn.insert('note_images', {
              'noteId': noteId,
              'imagePath': storedPath[image],
              'isDefault': image.isDefault ? 1 : 0,
              'sortOrder': i,
            });
          }
        }
        for (final task in tasks) {
          await txn.insert('tasks', task.toMap()..remove('id'));
        }
      });

      for (final path in replaced) {
        await _photos.delete(path);
      }
    } catch (_) {
      for (final name in created) {
        await _photos.delete(name);
      }
      rethrow;
    }

    return RestoreResult(
      notesAdded: notes.length,
      tasksAdded: tasks.length,
      alreadyPresent: alreadyPresent,
    );
  }

  // ── Parsing ─────────────────────────────────────────────────────────────────

  Note? _parseNote(Object? raw, bool isArchive) {
    if (raw is! Map<String, dynamic>) return null;
    final uuid = raw['uuid'];
    final title = raw['title'];
    final content = raw['content'];
    final date = raw['date'];
    if (title is! String || title.isEmpty) return null;
    if (content is! String || date is! String) return null;
    final parsedDate = DateTime.tryParse(date);
    if (parsedDate == null) return null;
    if (isArchive && (uuid is! String || uuid.isEmpty)) return null;

    final images = <NoteImage>[];
    if (isArchive) {
      final rawImages = raw['images'];
      if (rawImages is List) {
        for (final item in rawImages) {
          if (item is! Map<String, dynamic>) continue;
          final file = item['file'];
          final sortOrder = item['sortOrder'];
          if (file is! String || file.isEmpty) continue;
          images.add(NoteImage(
            noteId: 0,
            imagePath: file,
            isDefault: item['isDefault'] == true,
            sortOrder: sortOrder is int ? sortOrder : images.length,
          ));
        }
        images.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      }
    } else {
      final imagePath = raw['imagePath'];
      if (imagePath is String && !const ['', 'null'].contains(imagePath.trim())) {
        images.add(NoteImage(noteId: 0, imagePath: imagePath, isDefault: true));
      }
    }

    return Note(
      uuid: isArchive ? uuid as String : null,
      title: title,
      content: content,
      date: parsedDate,
      images: images,
    );
  }

  Task? _parseTask(Object? raw, bool isArchive) {
    if (raw is! Map<String, dynamic>) return null;
    final uuid = raw['uuid'];
    final title = raw['title'];
    final date = raw['date'];
    final reminderAt = raw['reminderAt'];
    if (title is! String || title.isEmpty || date is! String) return null;
    final parsedDate = DateTime.tryParse(date);
    if (parsedDate == null) return null;
    if (isArchive && (uuid is! String || uuid.isEmpty)) return null;
    return Task(
      uuid: isArchive ? uuid as String : null,
      title: title,
      date: parsedDate,
      isCompleted: raw['isCompleted'] == true || raw['isCompleted'] == 1,
      priority: TaskPriority.parse(raw['priority']),
      reminderAt: reminderAt is String ? DateTime.tryParse(reminderAt) : null,
    );
  }

  Future<bool> _legacyPhotoExists(String path) async =>
      p.isAbsolute(path) && await File(path).exists();

  static String _noteKey(Note n) =>
      jsonEncode([n.title, n.date.toIso8601String(), n.content]);

  static String _taskKey(Task t) =>
      jsonEncode([t.title, t.date.toIso8601String()]);

  static String _dateStamp(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

// ── Archive work, run off the UI thread ───────────────────────────────────────

/// Message: (zip path, manifest JSON, [(source path, name in archive)]).
void _writeArchive((String, String, List<(String, String)>) job) {
  final (zipPath, manifest, photos) = job;
  final encoder = ZipFileEncoder()..create(zipPath);
  try {
    encoder.addArchiveFile(
        ArchiveFile.string(BackupService._manifestName, manifest));
    for (final (source, name) in photos) {
      // Photos are already compressed; store them as they are.
      encoder.addFileSync(File(source), '${BackupService._photoPrefix}$name',
          ZipFileEncoder.store);
    }
  } finally {
    encoder.closeSync();
  }
}

/// Returns the manifest text (null if the archive has none or cannot be read)
/// and the names of the photos it contains.
(String?, List<String>) _readArchiveIndex(String zipPath) {
  final input = InputFileStream(zipPath);
  try {
    final archive = ZipDecoder().decodeStream(input);
    final manifest = archive.find(BackupService._manifestName);
    final bytes = manifest?.readBytes();
    return (
      bytes == null ? null : utf8.decode(bytes),
      [
        for (final file in archive.files)
          if (file.isFile && file.name.startsWith(BackupService._photoPrefix))
            file.name.substring(BackupService._photoPrefix.length)
      ],
    );
  } catch (_) {
    // A damaged archive can fail in many ways; all of them mean "unusable".
    return (null, const <String>[]);
  } finally {
    input.closeSync();
  }
}

/// Message: (zip path, [(name in archive, target path)]).
void _extractPhotos((String, List<(String, String)>) job) {
  final (zipPath, photos) = job;
  final input = InputFileStream(zipPath);
  try {
    final archive = ZipDecoder().decodeStream(input);
    for (final (name, target) in photos) {
      final entry = archive.find('${BackupService._photoPrefix}$name');
      if (entry == null) throw StateError('Photo $name is not in the backup');
      final output = OutputFileStream(target);
      try {
        entry.writeContent(output);
      } finally {
        output.closeSync();
      }
    }
  } finally {
    input.closeSync();
  }
}

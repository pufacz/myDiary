import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:memory_diary/models/note.dart';
import 'package:memory_diary/models/note_image.dart';
import 'package:memory_diary/providers/diary_provider.dart';
import 'package:memory_diary/services/database_service.dart';
import 'package:memory_diary/services/photo_storage.dart';

import 'test_env.dart';

void main() {
  final env = TestEnv();
  setUp(env.setUp);
  tearDown(env.tearDown);

  Note noteWith(List<String> paths, {DateTime? date}) => Note(
        title: 'Title',
        content: 'Content',
        date: date ?? DateTime(2024, 6, 12),
        images: [
          for (int i = 0; i < paths.length; i++)
            NoteImage(noteId: 0, imagePath: paths[i], isDefault: i == 0),
        ],
      );

  test('saving copies picked photos into the photo folder', () async {
    final picked = await env.pickedPhoto('IMG_1.JPG', [1, 2, 3]);
    final provider = DiaryProvider();
    final note = noteWith([picked]);
    await provider.addNote(note);

    final stored = note.images.single.imagePath;
    expect(PhotoStorage.isStored(stored), isTrue);
    expect(stored, endsWith('.jpg'));
    expect(env.storedPhotoNames(), [stored]);
    expect(await PhotoStorage.instance.fileFor(stored).readAsBytes(), [1, 2, 3]);

    // The database holds the file name, not the picker's path.
    final rows = await DatabaseService().getAllNoteImages();
    expect(rows.single['imagePath'], stored);

    // The copy survives the picker cache being cleared.
    await File(picked).delete();
    final reloaded = DiaryProvider();
    await reloaded.loadNotes();
    expect(reloaded.notes.single.uuid, note.uuid);
    expect(
      await PhotoStorage.instance
          .fileFor(reloaded.notes.single.coverImage!.imagePath)
          .exists(),
      isTrue,
    );
  });

  test('removing a photo or deleting the note deletes the files', () async {
    final provider = DiaryProvider();
    final note = noteWith([
      await env.pickedPhoto('a.jpg', [1]),
      await env.pickedPhoto('b.jpg', [2]),
    ]);
    await provider.addNote(note);
    expect(env.storedPhotoNames(), hasLength(2));

    // The editor works on copies of the images.
    final kept = note.images[1].copy()..isDefault = true;
    final edited = Note(
      id: note.id,
      uuid: note.uuid,
      title: note.title,
      content: note.content,
      date: note.date,
      images: [kept],
    );
    await provider.updateNote(edited);
    expect(env.storedPhotoNames(), [kept.imagePath]);
    expect(provider.notes.single.images.single.imagePath, kept.imagePath);

    await provider.deleteNote(note.id!);
    expect(env.storedPhotoNames(), isEmpty);
    expect(await DatabaseService().getAllNoteImages(), isEmpty);
  });

  test('loading adopts photos that older versions left outside the app',
      () async {
    final present = await env.pickedPhoto('old.jpg', [9, 9]);
    const gone = '/nowhere/gone.jpg';
    await DatabaseService().saveNote(
      {'uuid': 'u1', 'title': 't', 'content': 'c', 'date': '2023-01-01'},
      [
        {'imagePath': present, 'isDefault': 1, 'sortOrder': 0},
        {'imagePath': gone, 'isDefault': 0, 'sortOrder': 1},
      ],
    );

    final provider = DiaryProvider();
    await provider.loadNotes();
    final images = provider.notes.single.images;
    expect(PhotoStorage.isStored(images[0].imagePath), isTrue);
    expect(
        await PhotoStorage.instance.fileFor(images[0].imagePath).readAsBytes(),
        [9, 9]);
    // A photo that is already lost keeps its row, to show a placeholder.
    expect(images[1].imagePath, gone);
  });

  test('memories list each entry once and only from earlier years', () async {
    final now = DateTime.now();
    final otherDay = now.day == 1 ? 2 : 1;
    final provider = DiaryProvider();
    Future<void> add(String title, DateTime date) => provider
        .addNote(Note(title: title, content: 'c', date: date));

    await add('same day', DateTime(now.year - 4, now.month, now.day));
    await add('same month', DateTime(now.year - 4, now.month, otherDay));
    await add('this year', DateTime(now.year, now.month, now.day));
    await add('future', DateTime(now.year + 4, now.month, now.day));

    expect(provider.memoriesThisDay.map((n) => n.title), ['same day']);
    expect(provider.memoriesThisMonth.map((n) => n.title), ['same month']);
  });

  test('a removed entry keeps its photos until the undo window closes',
      () async {
    final provider = DiaryProvider();
    final note = noteWith([await env.pickedPhoto('a.jpg', [1])]);
    await provider.addNote(note);
    final stored = env.storedPhotoNames();

    final removed = await provider.removeNote(note.id!);
    expect(provider.notes, isEmpty);
    expect(env.storedPhotoNames(), stored);

    await provider.restoreNote(removed!);
    expect(provider.notes.single.uuid, note.uuid);
    final reloaded = DiaryProvider();
    await reloaded.loadNotes();
    expect(reloaded.notes.single.images.single.imagePath, stored.single);

    final again = await provider.removeNote(provider.notes.single.id!);
    await provider.discardPhotos(again!);
    expect(env.storedPhotoNames(), isEmpty);
  });
}

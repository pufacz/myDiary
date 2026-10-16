import 'package:flutter_test/flutter_test.dart';
import 'package:memory_diary/models/ids.dart';
import 'package:memory_diary/models/note.dart';
import 'package:memory_diary/models/note_image.dart';
import 'package:memory_diary/models/task.dart';

void main() {
  test('generateUuid returns distinct 32-character hex ids', () {
    final ids = {for (int i = 0; i < 100; i++) generateUuid()};
    expect(ids, hasLength(100));
    expect(ids.every((id) => RegExp(r'^[0-9a-f]{32}$').hasMatch(id)), isTrue);
  });

  test('Note survives a map round trip', () {
    final note = Note(
      id: 7,
      title: 'Zażółć',
      content: 'gęślą jaźń',
      date: DateTime(2024, 6, 12, 18, 30),
    );
    final copy = Note.fromMap(note.toMap());
    expect(copy.id, 7);
    expect(copy.uuid, note.uuid);
    expect(copy.title, note.title);
    expect(copy.content, note.content);
    expect(copy.date, note.date);
  });

  test('Note.coverImage prefers the default image, then the first', () {
    final a = NoteImage(noteId: 1, imagePath: 'a.jpg');
    final b = NoteImage(noteId: 1, imagePath: 'b.jpg', isDefault: true);
    final date = DateTime(2024);
    expect(Note(title: 't', content: 'c', date: date).coverImage, isNull);
    expect(
        Note(title: 't', content: 'c', date: date, images: [a, b]).coverImage,
        same(b));
    expect(Note(title: 't', content: 'c', date: date, images: [a]).coverImage,
        same(a));
  });

  test('NoteImage survives a map round trip and copy is independent', () {
    final image =
        NoteImage(id: 3, noteId: 1, imagePath: 'a.jpg', isDefault: true, sortOrder: 2);
    final restored = NoteImage.fromMap(image.toMap());
    expect(restored.id, 3);
    expect(restored.noteId, 1);
    expect(restored.imagePath, 'a.jpg');
    expect(restored.isDefault, isTrue);
    expect(restored.sortOrder, 2);

    final copy = image.copy()..isDefault = false;
    expect(image.isDefault, isTrue);
    expect(copy.imagePath, image.imagePath);
  });

  test('Task survives a map round trip', () {
    final task = Task(
      id: 4,
      title: 'Kupić mleko',
      date: DateTime(2026, 10, 13),
      isCompleted: true,
      priority: TaskPriority.high,
      reminderAt: DateTime(2026, 10, 13, 7, 45),
    );
    final map = task.toMap();
    expect(map['priority'], 'high');
    final copy = Task.fromMap(map);
    expect(copy.id, 4);
    expect(copy.uuid, task.uuid);
    expect(copy.title, task.title);
    expect(copy.date, task.date);
    expect(copy.isCompleted, isTrue);
    expect(copy.priority, TaskPriority.high);
    expect(copy.reminderAt, DateTime(2026, 10, 13, 7, 45));

    final reopened = copy.copyWith(isCompleted: false);
    expect(reopened.uuid, task.uuid);
    expect(reopened.reminderAt, task.reminderAt);
    expect(reopened.isCompleted, isFalse);
  });

  test('priorities parse from keys and from the old Polish words', () {
    expect(TaskPriority.parse('high'), TaskPriority.high);
    expect(TaskPriority.parse('low'), TaskPriority.low);
    expect(TaskPriority.parse('Ważne\r'), TaskPriority.high);
    expect(TaskPriority.parse('Średnie'), TaskPriority.medium);
    expect(TaskPriority.parse('Niskie'), TaskPriority.low);
    expect(TaskPriority.parse('Urgent'), TaskPriority.medium);
    expect(TaskPriority.parse(null), TaskPriority.medium);
  });
}

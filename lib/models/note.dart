import 'ids.dart';
import 'note_image.dart';

class Note {
  int? id;

  /// Stable identity that survives backup and restore.
  String uuid;
  String title;
  String content;
  DateTime date;
  List<NoteImage> images;

  Note({
    this.id,
    String? uuid,
    required this.title,
    required this.content,
    required this.date,
    List<NoteImage>? images,
  })  : uuid = uuid ?? generateUuid(),
        images = images ?? [];

  /// The cover (default) image, or the first one if none is marked.
  NoteImage? get coverImage {
    if (images.isEmpty) return null;
    return images.firstWhere(
      (img) => img.isDefault,
      orElse: () => images.first,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'uuid': uuid,
      'title': title,
      'content': content,
      'date': date.toIso8601String(),
    };
  }

  factory Note.fromMap(Map<String, dynamic> map) {
    return Note(
      id: map['id'],
      uuid: map['uuid'],
      title: map['title'],
      content: map['content'],
      date: DateTime.parse(map['date']),
    );
  }
}

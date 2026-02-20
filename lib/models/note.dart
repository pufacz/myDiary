import 'note_image.dart';

class Note {
  int? id;
  String title;
  String content;
  DateTime date;
  String? imagePath;
  List<NoteImage> images;

  Note({
    this.id,
    required this.title,
    required this.content,
    required this.date,
    this.imagePath,
    List<NoteImage>? images,
  }) : images = images ?? [];

  /// Returns the path of the cover (default) image.
  /// Falls back to [imagePath] for legacy/re-imported notes.
  String? get coverImagePath {
    if (images.isNotEmpty) {
      return images
          .firstWhere(
            (img) => img.isDefault,
            orElse: () => images.first,
          )
          .imagePath;
    }
    return imagePath;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'date': date.toIso8601String(),
      'imagePath': imagePath,
    };
  }

  factory Note.fromMap(Map<String, dynamic> map) {
    return Note(
      id: map['id'],
      title: map['title'],
      content: map['content'],
      date: DateTime.parse(map['date']),
      imagePath: map['imagePath'],
    );
  }
}

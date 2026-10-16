class NoteImage {
  int? id;
  int noteId;

  /// File name inside the app's photo folder once the note is saved.
  /// An absolute path means the file has not been copied there (a photo just
  /// picked in the editor, or a legacy row whose file could not be found).
  String imagePath;
  bool isDefault;
  int sortOrder;

  NoteImage({
    this.id,
    required this.noteId,
    required this.imagePath,
    this.isDefault = false,
    this.sortOrder = 0,
  });

  NoteImage copy() => NoteImage(
        id: id,
        noteId: noteId,
        imagePath: imagePath,
        isDefault: isDefault,
        sortOrder: sortOrder,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'noteId': noteId,
        'imagePath': imagePath,
        'isDefault': isDefault ? 1 : 0,
        'sortOrder': sortOrder,
      };

  factory NoteImage.fromMap(Map<String, dynamic> m) => NoteImage(
        id: m['id'],
        noteId: m['noteId'],
        imagePath: m['imagePath'],
        isDefault: m['isDefault'] == 1,
        sortOrder: m['sortOrder'] ?? 0,
      );
}

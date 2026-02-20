class NoteImage {
  int? id;
  int noteId;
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

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/ids.dart';

/// Owns the folder where the diary keeps its own copy of every photo.
///
/// The database stores only the file name; the folder is resolved at runtime
/// so a backup restored on another device still finds its photos.
class PhotoStorage {
  PhotoStorage._();
  static final PhotoStorage instance = PhotoStorage._();

  Directory? _dir;

  /// Must complete before any photo is displayed or saved.
  Future<void> init() async {
    if (_dir != null) return;
    final docs = await getApplicationDocumentsDirectory();
    await initAt(Directory(p.join(docs.path, 'photos')));
  }

  /// Uses [dir] as the photo folder. Split out from [init] for tests.
  Future<void> initAt(Directory dir) async {
    await dir.create(recursive: true);
    _dir = dir;
  }

  Directory get directory {
    final dir = _dir;
    if (dir == null) throw StateError('PhotoStorage.init() was not called');
    return dir;
  }

  /// Whether [imagePath] names a file inside the photo folder.
  static bool isStored(String imagePath) => !p.isAbsolute(imagePath);

  File fileFor(String imagePath) => File(isStored(imagePath)
      ? p.join(directory.path, p.basename(imagePath))
      : imagePath);

  /// A file name that is free to use in the photo folder, keeping the
  /// extension of [originalName].
  String newFileName(String originalName) {
    final ext = p.extension(originalName).toLowerCase();
    final safeExt = RegExp(r'^\.[a-z0-9]{1,5}$').hasMatch(ext) ? ext : '';
    return '${generateUuid()}$safeExt';
  }

  /// Copies [sourcePath] into the photo folder and returns the new file name.
  Future<String> importFile(String sourcePath) async {
    final name = newFileName(sourcePath);
    await File(sourcePath).copy(p.join(directory.path, name));
    return name;
  }

  /// Removes a stored photo. Paths outside the photo folder are left alone.
  Future<void> delete(String imagePath) async {
    if (!isStored(imagePath)) return;
    try {
      final file = fileFor(imagePath);
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // A leftover file wastes space but must not fail the caller.
    }
  }
}

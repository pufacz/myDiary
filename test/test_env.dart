import 'dart:io';

import 'package:memory_diary/services/database_service.dart';
import 'package:memory_diary/services/photo_storage.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// A throwaway database file and photo folder for one test.
class TestEnv {
  late Directory root;

  String get dbPath => p.join(root.path, 'test.db');
  Directory get photoDir => Directory(p.join(root.path, 'photos'));

  Future<void> setUp() async {
    sqfliteFfiInit();
    // Assigning the factory prints a warning, so do it once per test file.
    if (databaseFactoryOrNull != databaseFactoryFfi) {
      databaseFactory = databaseFactoryFfi;
    }
    root = await Directory.systemTemp.createTemp('memory_diary_test_');
    DatabaseService.pathOverride = dbPath;
    await PhotoStorage.instance.initAt(photoDir);
  }

  Future<void> tearDown() async {
    await DatabaseService().close();
    DatabaseService.pathOverride = null;
    await root.delete(recursive: true);
  }

  /// Creates a file standing in for a photo the picker just returned.
  Future<String> pickedPhoto(String name, List<int> bytes) async {
    final dir = Directory(p.join(root.path, 'picker_cache'));
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, name));
    await file.writeAsBytes(bytes);
    return file.path;
  }

  List<String> storedPhotoNames() => photoDir
      .listSync()
      .map((e) => p.basename(e.path))
      .toList()
    ..sort();
}

# Recommended Improvements

> Companion to [ANALYSIS.md](./ANALYSIS.md) — 2026-02-20

Improvements are grouped by priority: **High** (correctness / data safety), **Medium** (performance / UX), **Low** (polish / future-proofing).

---

## High Priority

### 1. Add Database Migration Support

**Problem:** `DatabaseService` has `version: 1` with no `onUpgrade` callback. Any future schema change (adding a column, renaming a field) will silently fail or crash for existing users.

**Fix:** Wire up `onUpgrade` in `openDatabase`:

```dart
// database_service.dart
await openDatabase(
  path,
  version: 2,                          // bump when schema changes
  onCreate: _createTables,
  onUpgrade: (db, oldVersion, newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE notes ADD COLUMN mood TEXT');
    }
  },
);
```

---

### 2. Prevent Duplicate Imports (JSON)

**Problem:** `ExportScreen._importJson()` calls `addNote` / `addTask` for every entry in the backup file. Running import twice doubles all data with no way to detect duplicates.

**Fix — Option A (upsert):** Store a stable `uuid` field in the model and use `insertOrReplace`.

**Fix — Option B (clear before import):** Prompt the user whether to replace or merge, then clear existing data before inserting.

```dart
// Quick fix — confirm before import
final confirmed = await showDialog<bool>(
  context: context,
  builder: (_) => AlertDialog(
    title: const Text('Import'),
    content: const Text('Replace all existing data with backup?'),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Anuluj')),
      TextButton(onPressed: () => Navigator.pop(context, true),  child: const Text('Zastąp')),
    ],
  ),
);
if (confirmed != true) return;
await diaryProvider.clearAll();  // add this method to provider
```

---

### 3. Validate Imported Data

**Problem:** CSV and JSON import blindly parses external files. Malformed files cause unhandled exceptions that crash the import silently (caught by a generic `catch`).

**Fix:** Validate required fields before inserting:

```dart
Note? _noteFromMap(Map<String, dynamic> map) {
  final title   = map['title']   as String?;
  final content = map['content'] as String?;
  final date    = map['date']    as String?;
  if (title == null || content == null || date == null) return null;
  return Note(title: title, content: content, date: DateTime.parse(date));
}
```

---

### 4. Validate API Key Before Saving

**Problem:** `SettingsScreen` saves any string as the Gemini API key. Users discover the key is invalid only when they try to use AI — with an unclear error message.

**Fix:** Send a cheap test request on save and surface the result:

```dart
Future<bool> validateApiKey(String key) async {
  try {
    final model = GenerativeModel(model: 'gemini-flash-latest', apiKey: key);
    await model.generateContent([Content.text('ping')]);
    return true;
  } catch (_) {
    return false;
  }
}
```

---

## Medium Priority

### 5. Optimise State Updates — Avoid Full Reload

**Problem:** Every `addNote`, `updateNote`, and `deleteNote` in `DiaryProvider` calls `loadNotes()`, which re-reads the entire table. With hundreds of entries this causes noticeable lag.

**Fix:** Update the in-memory list directly; only read the DB for the affected row:

```dart
Future<void> addNote(Note note) async {
  final id = await _db.insertNote(note);
  _notes.insert(0, note.copyWith(id: id));  // prepend (list is date DESC)
  notifyListeners();
}

Future<void> updateNote(Note note) async {
  await _db.updateNote(note);
  final index = _notes.indexWhere((n) => n.id == note.id);
  if (index != -1) _notes[index] = note;
  notifyListeners();
}

Future<void> deleteNote(int id) async {
  await _db.deleteNote(id);
  _notes.removeWhere((n) => n.id == id);
  notifyListeners();
}
```

Apply the same pattern to `TaskProvider`.

---

### 6. Move Memory Filtering to the Database

**Problem:** `MemoriesScreen` loads all notes into memory and filters by date at runtime. For large diaries this is wasteful.

**Fix:** Add a dedicated query to `DatabaseService`:

```dart
Future<List<Note>> getNotesByDayAndMonth(int day, int month) async {
  final db = await database;
  final rows = await db.rawQuery(
    '''SELECT * FROM notes
       WHERE CAST(strftime('%d', date) AS INTEGER) = ?
         AND CAST(strftime('%m', date) AS INTEGER) = ?
         AND CAST(strftime('%Y', date) AS INTEGER) != ?
       ORDER BY date DESC''',
    [day, month, DateTime.now().year],
  );
  return rows.map(Note.fromMap).toList();
}
```

---

### 7. Preserve Tab State on Navigation

**Problem:** Switching between bottom-nav tabs rebuilds the screen from scratch each time — scroll position is lost and the list re-renders.

**Fix:** Wrap each tab body in `AutomaticKeepAliveClientMixin` or use `IndexedStack`:

```dart
// main_screen.dart
body: IndexedStack(
  index: _selectedIndex,
  children: const [
    DiaryScreen(),
    MemoriesScreen(),
    TasksScreen(),
    ExportScreen(),
  ],
),
```

---

### 8. Cache the AIService Instance

**Problem:** `AddEditNoteScreen` creates a new `AIService()` object on every button press. Each instance reads from `FlutterSecureStorage` on construction — an async I/O call.

**Fix:** Instantiate once at the provider level or via a service locator, and share the same instance:

```dart
// main.dart — add AIService to MultiProvider or a top-level singleton
Provider<AIService>(create: (_) => AIService()),
```

---

### 9. Move AI Loading State to Provider

**Problem:** `_isGenerating` booleans live inside `AddEditNoteScreen`'s local state, making it impossible to observe AI status from other widgets or persist it across rebuilds.

**Fix:** Add loading state to `DiaryProvider` (or a dedicated `AiProvider`):

```dart
bool _isAiLoading = false;
bool get isAiLoading => _isAiLoading;

Future<String?> generateTitle(String content) async {
  _isAiLoading = true;
  notifyListeners();
  try {
    return await _aiService.generateTitle(content);
  } finally {
    _isAiLoading = false;
    notifyListeners();
  }
}
```

---

### 10. Add Input Length Limits

**Problem:** No max-length constraint on title or content fields. A user (or AI expansion) can produce arbitrarily long strings, which may cause UI overflow or slow DB writes.

**Fix:**

```dart
TextField(
  controller: _titleController,
  maxLength: 100,
  // ...
),
TextField(
  controller: _contentController,
  maxLength: 10000,
  maxLengthEnforcement: MaxLengthEnforcement.enforced,
  // ...
),
```

---

### 11. Handle Missing Image Files Gracefully

**Problem:** `note.imagePath` stores a local filesystem path. If the user deletes the photo from the gallery, the app will throw an exception when trying to display it.

**Fix:** Check file existence before rendering:

```dart
Widget _buildImage(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    return const Icon(Icons.broken_image, size: 48, color: Colors.grey);
  }
  return Image.file(file, fit: BoxFit.cover);
}
```

---

### 12. Implement ICS Export

**Problem:** The ICS card in `ExportScreen` is a visual placeholder with no functionality. It is the only export format that directly maps to tasks (due dates → calendar events).

**Suggested implementation:**

```dart
String _generateIcs(List<Task> tasks) {
  final sb = StringBuffer()
    ..writeln('BEGIN:VCALENDAR')
    ..writeln('VERSION:2.0')
    ..writeln('PRODID:-//MemoryDiary//EN');
  for (final task in tasks) {
    sb
      ..writeln('BEGIN:VEVENT')
      ..writeln('SUMMARY:${task.title}')
      ..writeln('DTSTART;VALUE=DATE:${DateFormat('yyyyMMdd').format(task.date)}')
      ..writeln('DESCRIPTION:Priority: ${task.priority}')
      ..writeln('END:VEVENT');
  }
  sb.writeln('END:VCALENDAR');
  return sb.toString();
}
```

---

## Low Priority

### 13. Introduce Proper Localisation (ARB / intl)

**Problem:** All user-facing strings are hard-coded Polish literals scattered across widgets. Adding a second language requires touching every file.

**Fix:** Use Flutter's built-in `flutter_localizations` with `.arb` files:

```
lib/l10n/
  app_pl.arb   # current strings
  app_en.arb   # English translation
```

This also makes the app accessible to a broader audience with minimal ongoing effort.

---

### 14. Add Pagination / Lazy Loading for Notes

**Problem:** `DiaryProvider.loadNotes()` fetches all rows with `ORDER BY date DESC` — no `LIMIT`/`OFFSET`. A diary with 1 000+ entries will load slowly and consume excessive memory.

**Fix:** Add paginated queries and expose a `loadMore()` method:

```dart
static const _pageSize = 30;
int _page = 0;

Future<void> loadMore() async {
  final batch = await _db.getNotesPage(offset: _page * _pageSize, limit: _pageSize);
  _notes.addAll(batch);
  _page++;
  notifyListeners();
}
```

Wire this to `ListView`'s `ScrollController` reaching the bottom.

---

### 15. Add Search Functionality

**Problem:** There is no way to search diary entries by keyword. With many entries this becomes a significant UX gap.

**Fix:** Add a search bar to `DiaryScreen` and a DB query:

```dart
Future<List<Note>> searchNotes(String query) async {
  final db = await database;
  return (await db.query(
    'notes',
    where: 'title LIKE ? OR content LIKE ?',
    whereArgs: ['%$query%', '%$query%'],
  )).map(Note.fromMap).toList();
}
```

---

### 16. Add Note Tagging / Categories

**Problem:** Notes cannot be organised beyond their date. Users who write frequently have no way to filter by topic.

**Suggested approach:**
- Add a `tags TEXT` column to the `notes` table (comma-separated, or a normalised join table)
- Render tags as `Chip` widgets on note cards
- Allow filtering the diary list by tag

---

### 17. Write Unit & Widget Tests

**Problem:** The project has no tests. The database service, providers, and export logic are all untested.

**Suggested test coverage:**

| Target | Test type |
|---|---|
| `Note.fromMap` / `toMap` | Unit test |
| `DatabaseService` CRUD | Integration test (in-memory DB) |
| `DiaryProvider` state transitions | Unit test with mocked DB |
| `ExportScreen` JSON round-trip | Widget / integration test |
| `AddEditNoteScreen` form validation | Widget test |

---

### 18. Add Biometric / PIN Lock

**Problem:** The app stores personal diary entries with no access control. Anyone who picks up an unlocked phone can read all entries.

**Suggested approach:** Use `local_auth` package to require biometrics or PIN on app launch:

```dart
final auth = LocalAuthentication();
final authenticated = await auth.authenticate(
  localizedReason: 'Odblokuj dziennik',
  options: const AuthenticationOptions(biometricOnly: false),
);
if (!authenticated) exit(0);
```

---

## Summary Table

| # | Improvement | Priority | Effort |
|---|---|---|---|
| 1 | Database migration support | High | Low |
| 2 | Prevent duplicate imports | High | Low |
| 3 | Validate imported data | High | Low |
| 4 | Validate API key before saving | High | Low |
| 5 | Optimise state updates | Medium | Medium |
| 6 | Move memory filtering to DB | Medium | Low |
| 7 | Preserve tab state | Medium | Low |
| 8 | Cache AIService instance | Medium | Low |
| 9 | Move AI state to provider | Medium | Medium |
| 10 | Input length limits | Medium | Low |
| 11 | Handle missing image files | Medium | Low |
| 12 | Implement ICS export | Medium | Medium |
| 13 | Proper localisation (ARB) | Low | Medium |
| 14 | Pagination / lazy loading | Low | Medium |
| 15 | Search functionality | Low | Medium |
| 16 | Note tagging / categories | Low | High |
| 17 | Unit & widget tests | Low | High |
| 18 | Biometric / PIN lock | Low | Medium |

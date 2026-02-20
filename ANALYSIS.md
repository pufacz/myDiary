# Memory Diary & Planner — App Analysis

> Generated: 2026-02-20

---

## Overview

**Memory Diary & Planner** is a Flutter-based mobile journaling app with integrated task management, retrospective memory browsing, data export, and Google Gemini AI assistance. The UI is entirely in Polish.

- **Package:** `memory_diary`
- **Version:** `1.0.0+1`
- **Flutter SDK:** `^3.10.4`
- **Target Platform:** Android (min SDK 21), iOS, Web, Desktop

---

## Project Structure

```
lib/
├── main.dart                     # App entry point, MultiProvider setup
├── models/
│   ├── note.dart                 # Note data model
│   └── task.dart                 # Task data model
├── providers/
│   ├── diary_provider.dart       # State management for notes
│   └── task_provider.dart        # State management for tasks
├── screens/
│   ├── main_screen.dart          # Root navigation (4-tab bottom nav)
│   ├── diary_screen.dart         # Note list view
│   ├── add_edit_note_screen.dart # Note create/edit form + AI buttons
│   ├── memories_screen.dart      # Retrospective "on this day" view
│   ├── tasks_screen.dart         # Task list with priority colours
│   ├── add_edit_task_screen.dart # Task create/edit form
│   ├── export_screen.dart        # JSON/CSV import/export
│   └── settings_screen.dart      # API key configuration
└── services/
    ├── database_service.dart     # SQLite singleton (sqflite)
    └── ai_service.dart           # Google Gemini AI integration
```

---

## Tech Stack

| Layer | Technology |
|---|---|
| Framework | Flutter / Dart |
| State management | Provider (`ChangeNotifier`) |
| Persistence | SQLite via `sqflite` |
| AI | Google Generative AI (`gemini-flash-latest`) |
| Secure storage | `flutter_secure_storage` |
| Image handling | `image_picker` + `native_exif` |
| Export | `csv`, `file_picker`, `path_provider` |
| Design system | Material Design 3 |

---

## Architecture

### Data Flow

```
User Action (UI)
  → Provider method (addNote / updateNote / deleteNote)
    → DatabaseService CRUD
      → Full list reload from DB
        → notifyListeners()
          → Consumer<Provider> widgets rebuild
```

### Navigation

```
MainScreen (BottomNavigationBar)
├── [0] DiaryScreen        → AddEditNoteScreen (push)
├── [1] MemoriesScreen     (read-only)
├── [2] TasksScreen        → AddEditTaskScreen (push)
└── [3] ExportScreen
     └── (AppBar) SettingsScreen (push)
```

---

## Features

### Diary (Pamiętnik)
- Create, read, update, delete diary notes
- Optional photo attachment (from gallery)
- EXIF date auto-fill from photo metadata
- AI-assisted title generation
- AI-assisted note expansion

### Memories (Wspomnienia)
- Shows notes from the same calendar day in prior years
- Shows notes from the same calendar month in prior years
- Read-only retrospective view

### Tasks (Zadania)
- Create, read, update, delete tasks with due date
- Three priority levels: High / Medium / Low (Polish: Ważne / Średnie / Niskie)
- Colour-coded priority borders (Red / Amber / Green)
- Inline completion toggle via checkbox

### Export (Eksport)
- **JSON:** Full backup/restore to app documents directory
- **CSV:** Export notes and tasks to user-selected directory; import via file picker
- **ICS:** Placeholder (not yet implemented)

### Settings
- Gemini API key stored in `flutter_secure_storage` (platform-encrypted)

---

## AI Integration

**Model:** `gemini-flash-latest` (speed-optimised)

| Feature | Trigger | Behaviour |
|---|---|---|
| Generate Title | "Generuj Tytuł" button | Produces a 5–7 word title from note content |
| Expand Note | "Rozwiń (AI)" button | Expands a short entry; preserves language and tone |

The API key must be entered manually in Settings before AI features are available.

---

## Strengths

- Clean separation of concerns (models / services / providers / screens)
- Consistent Material Design 3 UI with purple-pink gradient theme
- Local-first SQLite storage — fully offline capable
- Encrypted API key storage
- Practical feature set covering the core journaling workflow
- EXIF metadata extraction for automatic photo dating

---

## Known Weaknesses

See [IMPROVEMENTS.md](./IMPROVEMENTS.md) for full details and remediation steps.

| Area | Issue |
|---|---|
| Performance | Full list reload after every CRUD operation |
| Database | No migration system — schema changes require reinstall |
| Export | JSON import duplicates data on repeated runs |
| AI state | Loading state managed locally, not in provider |
| Validation | No max-length limits, no duplicate detection |
| Navigation | No state preservation when switching tabs |
| Memory screen | Runtime filtering instead of DB-level query |

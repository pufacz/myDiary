# Improvement Plan — Memory Diary & Planner

> Review date: 2026-10-13 · Reviewed at commit `e3b7641` ("ver 2.0")
> Supersedes the roadmap in [IMPROVEMENTS.md](IMPROVEMENTS.md) (status of its 18 items is in [Appendix A](#appendix-a--status-of-the-old-improvementsmd)).

## How this review was done

- Every file in [lib/](lib/) was read (about 3,950 lines), plus `pubspec.yaml`, the Android manifest and Gradle config, and the existing docs.
- **Nothing was run on a device.** Items marked *(verify on device)* are conclusions from reading the code, not observed behaviour.
- **`flutter analyze` could not run on this machine** — the analysis server crashed with "Too many open files" (an inotify limit on the PC, not a code problem). Run it locally before starting; this plan does not include analyzer findings.
- One bug (CSV round-trip, item 0.1) was reproduced with a small Dart script against the project's `csv` package.

## Decisions this plan is built on

| Question | Your answer | Effect on the plan |
|---|---|---|
| Goal | Personal use only | No store-release phase. Release-signing is kept only as far as it protects your data (5.1). |
| Platforms | Android only | iOS / desktop / web work is dropped; unused platform folders can be removed (5.2). |
| Backup | One ZIP file, you choose where | Phase 1 replaces the JSON backup with a ZIP that includes photos. |
| Priorities | Writing & reading · Tasks & reminders · clearer AI errors | Phases 2, 3 and 4. Search, tags, app lock and AI consent are parked ([Parked](#parked--not-in-this-plan)). |

## Summary

The app's structure is sound and most of the previous roadmap has been implemented. The serious problems are all about **keeping your data**:

1. Photos are stored by reference to a temporary cache file, so Android can delete them.
2. The backup does not contain photos, lives where you cannot reach it, and is deleted with the app.
3. "Import → Replace" deletes everything before checking that the file is usable, and silently drops extra photos.

> **Phases 0 and 1 are implemented in code (2026-10-13) but have not been run on a phone.** Until you have installed the new build, made a ZIP backup and restored it once, keep treating the data as unprotected: do not uninstall the app or clear its cache.

| Phase | Theme | Size | Status |
|---|---|---|---|
| 0 | Small bug fixes | about half a day | Implemented — see [status](#phase-0--small-bug-fixes) |
| 1 | Data safety: photo storage and ZIP backup | 2–3 days | Implemented, needs a device check — see [status](#phase-1--data-safety-photo-storage-and-zip-backup) |
| 2 | Writing & reading experience | 2–3 days | Implemented, needs a device check — see [status](#phase-2--writing--reading-experience) |
| 3 | Tasks & reminders | 2–3 days | Implemented, needs a device check — see [status](#phase-3--tasks--reminders) |
| 4 | Clearer AI errors | about half a day | Not started |
| 5 | Housekeeping | about half a day | 5.1 done; rest not started |

Sizes are rough estimates for focused work, not commitments. Effort per item: **S** under an hour, **M** a few hours, **L** a day or more.

---

## Phase 0 — Small bug fixes

Independent of each other; each can be its own commit.

**Status (2026-10-13): implemented.** 0.2–0.6 as described. 0.1 was not fixed but made moot: CSV import was removed under 1.6, so nothing reads those files back any more. The v4 database migration also cleans up the `"null\r"` image paths the bug left behind. Covered by automated tests except 0.3 and 0.4, which are editor behaviour and need a manual check.

### 0.1 CSV export → import corrupts priorities and image paths — S

Export writes rows ending in `\r\n` (the `csv` package default) but import parses with `eol: '\n'` ([export_screen.dart:387](lib/screens/export_screen.dart#L387)). Every row except the last keeps a trailing `\r` on its final column. Reproduced: priority comes back as `"Ważne\r"`.

- Tasks: the priority no longer matches `'Ważne' | 'Średnie' | 'Niskie'`, so the card turns blue, the task disappears from the "important" banner, and opening it in the editor hits a dropdown assertion (value not in the item list).
- Notes: an empty image path comes back as `"null\r"` and is stored as if it were a real path.

**Fix:** normalise line endings before parsing (`csvString.replaceAll('\r\n', '\n')`) and trim each cell. See also 1.6 for whether CSV import should stay at all.

### 0.2 Cancelling the note editor does not cancel photo changes — S

The editor copies the list but not the objects in it ([add_edit_note_screen.dart:44](lib/screens/add_edit_note_screen.dart#L44)). Tapping the star or removing a cover photo flips `isDefault` on the same `NoteImage` objects the diary list is showing ([lines 98](lib/screens/add_edit_note_screen.dart#L98) and [105](lib/screens/add_edit_note_screen.dart#L105)). Leave without saving and the list shows a different cover until the app restarts.

**Fix:** deep-copy the images when the editor opens (add `NoteImage.copy()`).

### 0.3 Adding a photo silently changes the entry date — S

Picking photos always overwrites the date with the first photo's EXIF date ([add_edit_note_screen.dart:90](lib/screens/add_edit_note_screen.dart#L90)) — including when editing an old entry or after you set the date by hand.

**Fix:** apply the EXIF date only on a new entry whose date has not been touched; otherwise show a snackbar offering it ("Use photo date 2024-06-12?").

### 0.4 Double-tapping Save creates duplicate entries — S

`_saveNote` ([add_edit_note_screen.dart:188](lib/screens/add_edit_note_screen.dart#L188)) and `_saveTask` ([add_edit_task_screen.dart:42](lib/screens/add_edit_task_screen.dart#L42)) await the database with the button still enabled.

**Fix:** an `_isSaving` flag that disables the button.

### 0.5 Unknown priority values break the task editor — S

Import accepts any non-empty priority string ([export_screen.dart:48](lib/screens/export_screen.dart#L48)). A value outside the three known ones triggers the same dropdown assertion as 0.1.

**Fix:** map unknown values to medium on import and on load. Superseded by the enum in 3.1 if that lands first.

### 0.6 Memories shows the same entry twice — S

"This month" includes the entries already listed under "this day" ([diary_provider.dart:23-28](lib/providers/diary_provider.dart#L23-L28)). Both filters also use `year != now.year`, so an entry dated in a future year counts as a memory.

**Fix:** exclude same-day entries from the month list; use `year < now.year`.

---

## Phase 1 — Data safety: photo storage and ZIP backup

Do this phase in order; 1.1 is a prerequisite for the backup.

**Status (2026-10-13): implemented, not yet run on a phone.** 23 automated tests pass on the PC, including migrations from schema v1 and v3 and export → wipe → restore with photos. What they cannot cover is listed under [Device checklist](#device-checklist-for-phases-0-and-1).

How the result differs from the text below:

- **"Flagged" missing photos** (1.1) are not marked in the database. A photo whose file is gone keeps its row and the entry shows a grey broken-image placeholder.
- **Photo copying for existing entries** (1.1) runs each time the diary loads rather than inside the schema migration, so a photo that could not be copied once is retried on the next start.
- **"Save to…" is offered only for files up to 100 MB** (1.3). Android's save dialog needs the whole file in memory; above that size only the share sheet is shown.
- **Merge** (1.4) skips items the diary already has; it never updates them. For the old JSON backup, which has no ids, "already has" means same title, date and text.
- **An empty backup is refused** (1.4) instead of being offered for Replace.
- **The old JSON backup** (1.4) appears as an extra "Restore old JSON backup" option only if that file still exists in the app's private folder. A `.json` file can also be picked through "Restore backup".
- **CSV import was removed** (1.6), following the default in open question 2.
- New code lives in [backup_service.dart](lib/services/backup_service.dart) and [photo_storage.dart](lib/services/photo_storage.dart); tests are in [test/](test/).

### 1.1 Copy photos into the app's own storage — M

`image_picker` returns a path to a temporary copy in the app's cache directory, and that path goes straight into the database ([add_edit_note_screen.dart:85](lib/screens/add_edit_note_screen.dart#L85)). Android may clear the cache when storage is low, and "Clear cache" in system settings removes it. The entry then shows no photo. *(verify on device: check where the stored paths point)*

**Do:**
- On save, copy each new photo to `<app documents>/photos/<uuid>.jpg`.
- Store only the **file name** in the database and resolve the full path at runtime, so a restore on another phone works.
- Migration to schema v4: for each existing row, copy the file if it still exists and rewrite the path. Rows whose file is already gone are kept and flagged, not deleted.
- Delete the file when a photo is removed from an entry or the entry is deleted (currently nothing ever cleans up).

**Be aware:** photos that Android has already evicted cannot be recovered by this change.

### 1.2 Make note saves atomic and tidy the schema — M

- Saving a note is several separate statements: update the note, delete all its image rows, re-insert them one by one ([diary_provider.dart:88-96](lib/providers/diary_provider.dart#L88-L96)). A crash in between leaves an entry without photos. Wrap in one transaction. Same for `deleteNote` ([database_service.dart:109-117](lib/services/database_service.dart#L109-L117)).
- Add `ON DELETE CASCADE` to the `note_images` foreign key and an index on `note_images(noteId)`.
- Loading runs one query per note for its images ([diary_provider.dart:33-40](lib/providers/diary_provider.dart#L33-L40)). Load all image rows in one query and group in memory.
- Add a stable `uuid` column to `notes` and `tasks` (same v4 migration). It is what makes "merge" import safe in 1.4.

### 1.3 ZIP export — M

What is wrong today:
- The JSON holds only the cover path, not the photo list and not the files ([note.dart:34-42](lib/models/note.dart#L34-L42)).
- It is written to the app's private documents folder ([export_screen.dart:179-182](lib/screens/export_screen.dart#L179-L182)). You cannot open that folder without root, and uninstalling deletes it.

**Do:** produce `memory-diary-YYYY-MM-DD.zip` containing

```
backup.json     { "schemaVersion": 1, "exportedAt": "...", "notes": [...], "tasks": [...] }
photos/         every file referenced by a note
```

Each note carries its `uuid` and an `images` array (`file`, `isDefault`, `sortOrder`). Hand the file to the system "Save to…" dialog, with the share sheet as a second option. Add the `archive` package; build the ZIP as a temp file on disk rather than in memory, since a photo diary can reach hundreds of MB.

Show the date of the last successful export on the screen.

### 1.4 ZIP restore that cannot destroy data — M

What is wrong today:
- Import only reads the fixed private path ([export_screen.dart:268-270](lib/screens/export_screen.dart#L268-L270)); you cannot pick a file.
- "Replace" clears both tables first and validates rows afterwards ([export_screen.dart:303-306](lib/screens/export_screen.dart#L303-L306)). A valid JSON file with no usable `notes` array leaves you with an empty diary.
- Imported notes get no image list, so after Replace every entry keeps at most its cover photo.

**Do:**
1. Pick the `.zip` with the file picker.
2. Parse and validate everything into memory first. Abort with a message if anything structural is wrong.
3. Confirm with real numbers: "Backup from 2026-10-01: 120 entries, 340 photos, 14 tasks. Replace your current 131 entries?"
4. Apply inside one database transaction; copy photos before committing.
5. Merge mode matches on `uuid`: existing entries are skipped or updated, never duplicated.

Keep reading the old `memory_diary_backup.json` for one version so an existing backup is not stranded.

### 1.5 Tests for the backup path — M

The only test is the Flutter template's counter test ([test/widget_test.dart](test/widget_test.dart)), which cannot pass against this app. Replace it with:

- model round-trips (`Note`, `NoteImage`, `Task`),
- database migrations v1 → current on an in-memory database (`sqflite_common_ffi`),
- export → wipe → import returns identical data, including photo order and cover.

This is the one area where tests pay for themselves immediately: a backup that has never been restored is not a backup.

### 1.6 Decide what CSV is for — S

Recommendation: keep **CSV export** (useful for a spreadsheet), remove **CSV import**. It cannot carry photos, has no replace/merge choice so re-importing duplicates everything, and recognises files only by `notes`/`tasks` in the file name.

Also: export writes with `File('$selectedDirectory/notes.csv')` into a folder chosen through the system picker ([export_screen.dart:209-228](lib/screens/export_screen.dart#L209-L228)). On Android 11+ that direct write is likely refused by scoped storage *(verify on device)*. Use the same "Save to…" route as the ZIP.

---

## Phase 2 — Writing & reading experience

**Status (2026-10-14): implemented, not yet run on a phone.** All seven items are in. The automated tests cover the read-only view, the discard guard, Polish date pickers, dark mode following the system, and undo of a deleted entry. Differences from the text below:

- **2.2:** Save is in the app bar *and* still at the bottom of the form.
- **2.3:** the guard is on the entry editor only (the task form is a single line), and there is no draft autosave.
- **2.4:** reorder photos by long-pressing a thumbnail and dragging. Double-tap zooms in the viewer as well as pinch.
- **2.5:** priority colours (red / amber / green) and a few accent colours stay fixed because they read well on both backgrounds; everything else comes from the theme.
- **2.7:** undo lasts 5 seconds. A deleted entry's photo files are removed only after that.

### 2.1 Read-only entry view — M

Tapping a card opens the editor directly ([diary_screen.dart:229-235](lib/screens/diary_screen.dart#L229-L235), [memories_screen.dart:104-109](lib/screens/memories_screen.dart#L104-L109)). There is nowhere to simply read an entry, and it is easy to change an old memory by accident.

**Do:** a view screen with the full text, a swipeable photo pager, the date, and an Edit button. Cards open the view; the view opens the editor.

### 2.2 A bigger, friendlier editor — S

- The content field is fixed at five lines ([add_edit_note_screen.dart:319](lib/screens/add_edit_note_screen.dart#L319)). Let it grow with the text (`minLines: 8, maxLines: null`).
- Add `textCapitalization: TextCapitalization.sentences`.
- The 10,000-character limit is enforced with the counter hidden ([lines 312-317](lib/screens/add_edit_note_screen.dart#L312-L317)); typing just stops. Show the counter when close to the limit, or raise the limit.
- Put Save in the app bar so it is reachable with the keyboard open.

### 2.3 Unsaved-changes guard — S

Back discards everything without asking. Add a `PopScope` with a "Discard changes?" dialog when the form is dirty. Optional follow-up: autosave a draft of a new entry.

### 2.4 Photos — M

- **Full-screen viewer** with pinch-zoom (`PageView` + `InteractiveViewer`, no new dependency).
- **Take a photo** from the camera, not only the gallery (`ImageSource.camera`; `image_picker` already supports it).
- **Reorder** by drag — `sortOrder` already exists in the schema.
- **Lighter thumbnails:** list cards decode the full-resolution file for a 120 px strip ([diary_screen.dart:242](lib/screens/diary_screen.dart#L242)). Pass `cacheWidth` to cut memory use and scrolling jank.

### 2.5 Dark mode — M

`MaterialApp` defines no `darkTheme` ([main.dart:30-37](lib/main.dart#L30-L37)), and the screens contain roughly 80 hard-coded colours (`Colors.black87`, `Colors.grey[50]`, `Colors.amber.shade50`, …) that would be unreadable on a dark background.

**Do:** add `darkTheme` from the same seed colour, follow the system setting, and replace the hard-coded colours with `Theme.of(context).colorScheme` roles.

### 2.6 Dates and pickers in your language — S

- The app does not register localisation delegates, so the date picker is always in English whatever language is selected. Add `flutter_localizations` and set `locale` from `SettingsProvider`.
- Dates are shown as `2026-10-13` everywhere. Use a locale-aware format ("wtorek, 13 października 2026").

### 2.7 Undo after delete — S

Replace the confirm dialog with delete + "Undo" snackbar, for both entries and tasks. Fewer taps, and safer than a dialog people confirm by reflex.

---

## Phase 3 — Tasks & reminders

**Status (2026-10-14): implemented, not yet run on a phone.** The automated tests cover the sections, the banner, reminder scheduling decisions, the calendar file format and the v5 migration. The phone has to confirm that notifications actually appear. Differences from the text below:

- **3.1:** the database is now at schema v5, and the backup format is version 2 (it still reads version 1 files). A backup made with this build cannot be restored by an older build.
- **3.3:** the banner also lets you tick a task off, with undo.
- **3.4:** a reminder is a time on the task's due date (default from open question 3). Android asks for notification permission the first time you set one. Delivery is inexact and **may be a few minutes late**. Reminders are re-created on every app start, after a restore, and by Android after a reboot or app update. Notification text uses the language the app was set to when the reminder was scheduled.
- **3.5:** completed tasks are left out of the calendar file. Tasks with a reminder carry an alarm, which some calendar apps ignore on import.

### 3.1 Priority as a proper type — M

The database stores the Polish display words, and code compares against them literally ([diary_screen.dart:22](lib/screens/diary_screen.dart#L22), [tasks_screen.dart:55-59](lib/screens/tasks_screen.dart#L55-L59), [add_edit_task_screen.dart:22-23](lib/screens/add_edit_task_screen.dart#L22-L23)). The model's own comment says the values are `'High', 'Medium', 'Low'` ([task.dart:6](lib/models/task.dart#L6)), which is not true.

**Do:** a `TaskPriority` enum stored as `high | medium | low`, with a migration that converts existing rows. Do this first — everything else in this phase touches the same code.

### 3.2 A task list that shows what matters — M

Today it is one flat list sorted by date, with completed tasks mixed in forever.

**Do:** sections for **Overdue** (highlighted), **Today**, **Upcoming**, and **Done** (collapsed). Sort by date, then priority.

### 3.3 Fix the "important tasks" banner — S

It shows important tasks due today or tomorrow only ([diary_screen.dart:24](lib/screens/diary_screen.dart#L24)). An important task you missed vanishes from the banner the next day — exactly when it matters most.

**Do:** include overdue tasks, marked as such. Optionally allow ticking a task off from the banner.

### 3.4 Reminders — L

The app has no notifications, so a task only reminds you if you open the app.

**Do:**
- Optional time of day on a task; new nullable column `reminderAt`.
- `flutter_local_notifications` + `timezone`.
- Android 13+ needs the notification permission requested at runtime. Use inexact scheduling to avoid the exact-alarm permission.
- Cancel on complete/delete; reschedule on edit, after a restore, and after reboot.

A cheaper alternative is a single morning notification ("3 tasks today, 1 overdue") instead of per-task times — see [Open questions](#open-questions).

### 3.5 Calendar export that calendars accept — M

The current `.ics` ([export_screen.dart:98-120](lib/screens/export_screen.dart#L98-L120)) is likely to be rejected or mis-read:

- no `UID` or `DTSTAMP` (both required by the iCalendar standard),
- `STATUS:COMPLETED` is not a valid status for an event,
- `DTEND` equals `DTSTART` (an all-day event must end on the following day),
- `\n` line endings instead of `\r\n`; `;` and `\` are not escaped,
- the description is hard-coded in Polish.

It is also saved to the private app folder ([lines 136-139](lib/screens/export_screen.dart#L136-L139)), where no calendar app can open it.

**Do:** generate valid events (use the `uuid` from 1.2 as `UID`) and open the share sheet so the file can go straight to a calendar app.

---

## Phase 4 — Clearer AI errors

### 4.1 Typed, translated errors — M

A missing key currently reaches the user as
`Błąd AI: Exception: Failed to generate title: Exception: API Key not found. Please set it in Settings.`
— nested, English, and raw ([ai_service.dart:39](lib/services/ai_service.dart#L39), [58](lib/services/ai_service.dart#L58); [add_edit_note_screen.dart:127-133](lib/screens/add_edit_note_screen.dart#L127-L133)).

**Do:** `AIService` throws an `AiException` with a kind — `noKey`, `invalidKey`, `network`, `quota`, `blocked`, `empty`, `unknown` — and the screen maps each to a short message in all three languages.

### 4.2 "Expand" hides failures — S

When a request fails, the method returns your original text as if it were a result ([ai_service.dart:110-112](lib/services/ai_service.dart#L110-L112)). With no network you get a sheet offering "Version 1" and "Version 2", both identical to what you wrote, and no error.

**Do:** if all variants fail, raise the error; if one fails, show only the one that worked.

### 4.3 From the error to the fix — S

- `noKey` / `invalidKey`: snackbar with a **Settings** action that opens the settings screen.
- Add a 30-second timeout; today a bad connection leaves the progress bar running indefinitely.

### 4.4 Settings: tell me what is actually wrong — S

- Any validation failure other than "invalid key" is reported as a network error ([settings_screen.dart:66-75](lib/screens/settings_screen.dart#L66-L75)), including quota exceeded.
- The key cannot be removed: saving an empty field is rejected ([settings_screen.dart:36](lib/screens/settings_screen.dart#L36)). Add a "Remove key" action.
- Add a show/hide toggle on the key field.

---

## Phase 5 — Housekeeping

### 5.1 Give the app a signing key you control — S — *do this early*

Release builds are signed with the debug key ([android/app/build.gradle.kts](android/app/build.gradle.kts)). That key lives on this PC only. If it is lost (new computer, reinstalled system), Android will refuse to update the installed app, and the only way forward is to uninstall — **which deletes the diary database**.

**Do:** create a real keystore, reference it from Gradle, and keep a copy somewhere safe. With Phase 1 done, a ZIP backup is the fallback.

**Status (2026-10-14): done.** The keystore is a copy of this PC's debug key with a new password, so no uninstall is needed if the phone's app was built here. Debug, release and profile builds all use it; a release build without `android/key.properties` fails instead of falling back. Details and install instructions are in the README under [Signing key](README.md#-signing-key). **Still to do by you:** back up the keystore and `key.properties`.

Two things found along the way:

- **The phone's app may already be signed with a lost key.** This PC's debug key was created on 2026-04-19, but every commit is from January–February 2026. If the installed app was built before that date, or on another machine, no build from this PC can update it.
- **`flutter install` always uninstalls first, and `flutter run` uninstalls when an install fails.** Checked in the Flutter tool source (`commands/install.dart`, `android/android_device.dart`). Either one would delete the diary. Install with `adb install -r` or by opening the APK on the phone; both refuse without deleting.

### 5.2 Remove what is not used — S

- Platform folders `ios/`, `linux/`, `macos/`, `windows/`, `web/` — the database layer does not work on desktop or web as written. Recoverable later with `flutter create --platforms=…`.
- Dependencies with no import anywhere in `lib/`: `permission_handler`, `cupertino_icons`.
- Root clutter: `ikona.jpeg` (1.1 MB), `new_icon.png` (475 KB), and four deleted-but-uncommitted screenshots (`Main.png`, `Settings.png`, `Wybierz.png`, `overflow.png`).

### 5.3 Bring the paperwork in line — S

- `pubspec.yaml` says `1.0.0+1`; the last commit is "ver 2.0".
- `pubspec.yaml` description is still "A new Flutter project."
- [README.md](README.md) advertises a "This Week" memories view that does not exist, and does not mention AI, languages or themes.
- [ANALYSIS.md](ANALYSIS.md) is out of date (says the UI is Polish-only and that there are no migrations).

### 5.4 Check Android auto-backup — S *(verify on device)*

`android:allowBackup` is not set, so Android's default cloud backup applies. `flutter_secure_storage` (which holds the Gemini key) is known to misbehave when its data is restored onto a different device. Either exclude it with backup rules or handle a failed read by asking for the key again.

---

## Device checklist for Phases 0 and 1

None of this could be checked without a phone. Do it once on the real device, in this order, before relying on the backup.

1. **Before updating:** note how many entries have photos.
2. **Install the new build over the old one** with `adb install -r …/app-release.apk` or by opening the APK on the phone — **not** with `flutter install` or `flutter run` (see 5.1). Open the diary: every entry should still be there, and photos that were visible before should still be visible. Entries whose photo was already lost show a grey placeholder.
   - If Android says the app is **not installed** or the package **conflicts**, the phone's app was signed with a different key. Nothing has been lost; stop there and tell me before doing anything else.
3. **Create backup → Save to…** and pick a folder outside the app (Downloads, Drive). Check the ZIP is there and opens: it should contain `backup.json` and a `photos` folder.
4. **Create backup → Share…** and send it somewhere (Drive, e-mail to yourself).
5. **Restore backup**, pick the ZIP, check the numbers in the dialog, choose **Merge**. Nothing should be added.
6. Add a throw-away entry with a photo, then **Restore → Replace**. The throw-away entry should be gone and everything else unchanged, photos included.
7. In the editor: add two photos to a new entry, change the cover star, press back without saving — the list should be unchanged. Add a photo to an old entry — the date should not move; a "Use photo date?" bar appears instead.
8. **Export CSV** through both Save and Share.

**Phases 2 and 3** (after the steps above):

9. **Dark mode:** switch the phone to dark mode and look through every tab, the entry view, both editors and Settings. Report anything unreadable.
10. **Entry view:** tap an entry — it opens read-only. Swipe its photos, tap one, pinch and double-tap to zoom. Edit from the pencil.
11. **Editor:** take a photo with the camera; reorder photos by long-press and drag; type something and press back — "Discard changes?" should appear.
12. **Undo:** delete an entry with photos, tap Undo — it comes back with its photos. Same for a task.
13. **Reminder:** create a task for today with a reminder 5 minutes ahead. Allow notifications when asked. Lock the phone and wait; the notification may come a few minutes late. Then set one 10 minutes ahead and restart the phone before it is due; it should still arrive.
14. **Calendar:** Export ICS → Share → your calendar app. Open tasks should appear as all-day events on their due dates.

If step 2 loses anything, stop and tell me before doing anything else — the old data is still in the database at that point.

## Parked — not in this plan

Deliberately left out based on your priorities. Listed so they are not forgotten.

| Item | Note |
|---|---|
| Search | Becomes important as the diary grows; a simple `LIKE` query is a small job. |
| Tags / mood | Needs a schema change; do it together with search. |
| "This week" in Memories, calendar view | In the original spec ([app.md](app.md)) but never built. |
| App lock (biometric / PIN) | The diary is readable by anyone holding the unlocked phone. |
| AI consent notice | Entry text is sent to Google when you use the AI buttons; the app never says so. Fine for you, relevant if anyone else uses it. |
| AI package | I believe Google has deprecated the `google_generative_ai` Dart package in favour of Firebase AI Logic. **Not verified** — pub.dev did not confirm it when checked. Look before investing more in the AI layer. |
| ARB-based localisation | The hand-written `AppStrings` class works for three languages. Not worth migrating now. |
| Pagination | All notes are held in memory. Fine for thousands of entries once thumbnails are fixed (2.4). |
| Database encryption, store release | Out of scope for personal use. |

## Open questions

Defaults I would assume are in **bold**; tell me where you disagree.

1. ~~**Lost photos.**~~ Decided by default: entries keep a "photo missing" placeholder. Re-attaching already works by editing the entry and adding the photo again.
2. ~~**CSV import.**~~ Decided by default: removed, export kept.
3. ~~**Reminders.**~~ Decided by default: a time per task.
4. **Platform folders.** OK to delete `ios/`, `linux/`, `macos/`, `windows/`, `web/`? (**default: yes**)
5. **Old docs.** Delete `IMPROVEMENTS.md` and `ANALYSIS.md` once this plan is adopted (**default**), or keep them as history?
6. ~~**Dark mode.**~~ Decided by default: follows the system setting.
7. **First-run language.** Stay Polish by default (**default**), or pick from the phone's language?
8. **Entry time.** Entries have a date only. Do you want a time of day too, for several entries per day?

---

## Appendix A — Status of the old IMPROVEMENTS.md

| # | Item | Status |
|---|---|---|
| 1 | Database migrations | Done (schema v3) |
| 2 | Prevent duplicate imports | Done for JSON; **not** for CSV → 1.6 |
| 3 | Validate imported data | Partly — rows are validated, but only after "Replace" has cleared the tables → 1.4 |
| 4 | Validate API key | Done; error reporting too coarse → 4.4 |
| 5 | Avoid full reload | Done |
| 6 | Memories filtering | Done in memory rather than SQL; has a duplicate bug → 0.6 |
| 7 | Preserve tab state | Done (`IndexedStack`) |
| 8 | Cache `AIService` | Done |
| 9 | AI loading state in provider | Not done; not needed |
| 10 | Input length limits | Done; counter hidden → 2.2 |
| 11 | Missing image files | Done (placeholder); root cause not addressed → 1.1 |
| 12 | ICS export | Implemented but invalid and unreachable → 3.5 |
| 13 | Localisation | Done differently: hand-written `AppStrings`, three languages |
| 14 | Pagination | Not done; parked |
| 15 | Search | Not done; parked |
| 16 | Tags | Not done; parked |
| 17 | Tests | Not done → 1.5 |
| 18 | Biometric lock | Not done; parked |

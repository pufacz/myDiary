# Memory Diary & Planner

A personal diary and planner application built with Flutter, designed to help you capture moments, reflect on memories, and organize your future tasks.

## 📱 Features

### 1. Diary & Notes ✍️
- **Create Entries**: Easily add daily diary entries with text descriptions.
- **Photo Attachments**: Enhance your memories by adding photos to your entries (using `image_picker`).
- **Media Management**: Efficiently manages image paths in the local database.

### 2. Memories (Retro System) 🕰️
Rediscover your past with the "Memories" feature. The app automatically filters and presents past entries from:
- **On This Day**: See what happened exactly 1, 2, or more years ago today.
- **This Week**: Browse memories from the same calendar week in previous years.
- **This Month**: Reflect on your month in history.

### 3. Future Tasks & To-Do List ✅
- **Planning**: Schedule tasks for specific future dates.
- **Task Management**: Overdue, Today, Upcoming and Done sections; important tasks also show on the diary page.
- **Reminders**: Optional notification at a chosen time on the due date.
- **Calendar**: Share open tasks as an `.ics` file with any calendar app.
- **Organization**: Keep your future goals organized and accessible.

### 4. Data Management & Export 💾
- **Backup & Restore**: One ZIP file with all entries, tasks and photos, saved or shared wherever you choose, and restored from the same file.
- **Export**: CSV export for spreadsheets.
- **Calendar Integration**: (Planned) Integration with system calendars.

## 🛠️ Technology Stack

- **Framework**: [Flutter](https://flutter.dev/) (Dart)
- **State Management**: [Provider](https://pub.dev/packages/provider)
- **Database**: [sqflite](https://pub.dev/packages/sqflite) (SQLite) for robust local data storage and date filtering.
- **UI/UX**: Material 3 Design for a modern and clean aesthetic.
- **Plugins**:
  - `image_picker`: For selecting images.
  - `intl`: For date formatting and internationalization.
  - `path_provider`: For accessing filesystem locations.
  - `csv` & `file_picker`: For data export functionalities.
  - `permission_handler`: For managing app permissions.

## 🚀 Getting Started

To run this project locally:

1.  **Prerequisites**: Ensure you have Flutter installed and set up on your machine.

2.  **Clone the repository**:
    ```bash
    git clone <repository-url>
    cd myDiary
    ```

3.  **Install dependencies**:
    ```bash
    flutter pub get
    ```

4.  **Run the app**:
    ```bash
    flutter run
    ```

## 🔑 Signing key

Every build that will be installed on the phone must be signed with the same key. If the key changes, Android refuses the update, and the only way forward is to uninstall — which deletes the diary.

- **Keystore:** `~/keystores/memory_diary.keystore`
- **Passwords and alias:** `android/key.properties` (not in git)
- **Certificate SHA-256:** `11:FF:D8:8F:B7:7E:2B:1D:A9:58:08:2B:03:4E:16:3B:9D:EE:91:7C:AD:B4:C9:75:E2:CC:63:DD:92:9E:60:D3`

The keystore holds the same key this PC has used for debug builds since 2026-04-19, under a new password, so builds made here keep updating an app that was installed from this PC.

**Back up both files together** somewhere off this computer (password manager, encrypted USB stick). On a new computer, copy the keystore back and put `key.properties` in `android/`, adjusting `storeFile` if the path changed. Without `key.properties`, debug builds fall back to that machine's debug key and release builds stop with an error.

### Installing on the phone

Use one of these; both keep the app's data and refuse, without deleting anything, if the key does not match:

```bash
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

or copy the APK to the phone and open it there.

**Do not use `flutter install`**: it always uninstalls the app first, deleting the diary. `flutter run` is safe while the key matches, but if the install fails for any reason it uninstalls the app and tries again.

## 📄 License

[Add your license here, e.g., MIT, Apache 2.0]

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
- **Task Management**: Simple check-box interface to track task completion.
- **Organization**: Keep your future goals organized and accessible.

### 4. Data Management & Export 💾
- **Export**: Backup your data with JSON or CSV export functionality.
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

## 📄 License

[Add your license here, e.g., MIT, Apache 2.0]

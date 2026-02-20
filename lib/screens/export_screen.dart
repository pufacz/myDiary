import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';

import '../providers/diary_provider.dart';
import '../providers/task_provider.dart';
import '../models/note.dart';
import '../models/task.dart';

enum _ImportMode { replace, merge }

class ExportScreen extends StatelessWidget {
  const ExportScreen({super.key});

  // ---------- safe parsers ----------

  /// Returns null if required fields are missing or the date is malformed.
  Note? _noteFromMap(Map<String, dynamic> map) {
    final title = map['title'] as String?;
    final content = map['content'] as String?;
    final dateStr = map['date'] as String?;
    if (title == null || title.isEmpty) return null;
    if (content == null) return null;
    if (dateStr == null) return null;
    try {
      return Note(
        title: title,
        content: content,
        date: DateTime.parse(dateStr),
        imagePath: map['imagePath'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  /// Returns null if required fields are missing or the date is malformed.
  Task? _taskFromMap(Map<String, dynamic> map) {
    final title = map['title'] as String?;
    final dateStr = map['date'] as String?;
    final priority = map['priority'] as String?;
    if (title == null || title.isEmpty) return null;
    if (dateStr == null) return null;
    if (priority == null || priority.isEmpty) return null;
    try {
      return Task(
        title: title,
        date: DateTime.parse(dateStr),
        isCompleted: map['isCompleted'] == 1 || map['isCompleted'] == true,
        priority: priority,
      );
    } catch (_) {
      return null;
    }
  }

  // ---------- import mode dialog ----------

  Future<_ImportMode?> _showImportModeDialog(BuildContext context) {
    return showDialog<_ImportMode>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Import danych'),
        content: const Text(
          'Jak chcesz zaimportować dane?\n\n'
          '• Zastąp — usuwa istniejące dane i importuje kopię\n'
          '• Scal — dodaje dane z kopii do istniejących',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Anuluj'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, _ImportMode.merge),
            child: const Text('Scal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, _ImportMode.replace),
            child: const Text('Zastąp'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportByType(BuildContext context, String type) async {
    if (type == 'JSON') {
      await _exportJSON(context);
    } else if (type == 'CSV') {
      await _exportCSV(context);
    } else if (type == 'ICS') {
      await _exportICS(context);
    }
  }

  // #12 — ICS export: tasks become VEVENT calendar entries
  String _buildIcsContent(List<Task> tasks) {
    final fmt = DateFormat('yyyyMMdd');
    final sb = StringBuffer()
      ..writeln('BEGIN:VCALENDAR')
      ..writeln('VERSION:2.0')
      ..writeln('PRODID:-//MemoryDiary//EN')
      ..writeln('CALSCALE:GREGORIAN');
    for (final task in tasks) {
      final safeTitle = task.title.replaceAll(',', '\\,').replaceAll('\n', '\\n');
      sb
        ..writeln('BEGIN:VEVENT')
        ..writeln('SUMMARY:$safeTitle')
        ..writeln('DTSTART;VALUE=DATE:${fmt.format(task.date)}')
        ..writeln('DTEND;VALUE=DATE:${fmt.format(task.date)}')
        ..writeln('DESCRIPTION:Priorytet: ${task.priority}')
        ..writeln('STATUS:${task.isCompleted ? 'COMPLETED' : 'NEEDS-ACTION'}')
        ..writeln('END:VEVENT');
    }
    sb.writeln('END:VCALENDAR');
    return sb.toString();
  }

  Future<void> _exportICS(BuildContext context) async {
    try {
      final taskProvider = Provider.of<TaskProvider>(context, listen: false);
      if (taskProvider.tasks.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Brak zadań do eksportu.')),
          );
        }
        return;
      }
      final icsContent = _buildIcsContent(taskProvider.tasks);
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/memory_diary_tasks.ics');
      await file.writeAsString(icsContent);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Zapisano ICS w: ${file.path}')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Błąd eksportu ICS: $e')),
        );
      }
    }
  }

  Future<void> _importByType(BuildContext context, String type) async {
    if (type == 'JSON') {
      await _importJSON(context);
    } else if (type == 'CSV') {
      await _importCSV(context);
    }
  }

  Future<void> _exportJSON(BuildContext context) async {
    try {
      final diaryProvider = Provider.of<DiaryProvider>(context, listen: false);
      final taskProvider = Provider.of<TaskProvider>(context, listen: false);

      final Map<String, dynamic> data = {
        'notes': diaryProvider.notes.map((n) => n.toMap()).toList(),
        'tasks': taskProvider.tasks.map((t) => t.toMap()).toList(),
      };

      final jsonString = jsonEncode(data);
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/memory_diary_backup.json');
      await file.writeAsString(jsonString);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Zapisano kopię w: ${file.path}')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Błąd eksportu JSON: $e')),
        );
      }
    }
  }

  Future<void> _exportCSV(BuildContext context) async {
    try {
      final diaryProvider = Provider.of<DiaryProvider>(context, listen: false);
      final taskProvider = Provider.of<TaskProvider>(context, listen: false);

      // Pick directory
      String? selectedDirectory = await FilePicker.platform.getDirectoryPath();

      if (selectedDirectory == null) {
        // User canceled
        return;
      }

      // Check/Request storage permission if needed (mostly for older Android or specific scopes)
      // For managed storage, getDirectoryPath might just return a usable path or URI.
      // If path is not writable, we'll catch exception.
      
      // Export Notes
      List<List<dynamic>> notesRows = [];
      notesRows.add(['id', 'title', 'content', 'date', 'imagePath']);
      for (var note in diaryProvider.notes) {
        notesRows.add([note.id, note.title, note.content, note.date.toIso8601String(), note.imagePath]);
      }
      String notesCsv = const ListToCsvConverter().convert(notesRows);
      final notesFile = File('$selectedDirectory/notes.csv');
      await notesFile.writeAsString(notesCsv);

      // Export Tasks
      List<List<dynamic>> tasksRows = [];
      tasksRows.add(['id', 'title', 'date', 'isCompleted', 'priority']);
      for (var task in taskProvider.tasks) {
        tasksRows.add([task.id, task.title, task.date.toIso8601String(), task.isCompleted ? 1 : 0, task.priority]);
      }
      String tasksCsv = const ListToCsvConverter().convert(tasksRows);
      final tasksFile = File('$selectedDirectory/tasks.csv');
      await tasksFile.writeAsString(tasksCsv);

       if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Zapisano CSV w: $selectedDirectory')),
        );
      }

    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Błąd eksportu CSV: $e')),
        );
      }
    }
  }

  Future<void> _importJSON(BuildContext context) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/memory_diary_backup.json');

      if (!await file.exists()) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Brak pliku kopii zapasowej (memory_diary_backup.json)')),
          );
        }
        return;
      }

      // Ask the user how to handle existing data before touching anything.
      if (!context.mounted) return;
      final mode = await _showImportModeDialog(context);
      if (mode == null) return; // user cancelled

      final jsonString = await file.readAsString();
      final dynamic decoded = jsonDecode(jsonString);
      if (decoded is! Map<String, dynamic>) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Nieprawidłowy format pliku JSON')),
          );
        }
        return;
      }
      final data = decoded;

      if (!context.mounted) return;
      final diaryProvider = Provider.of<DiaryProvider>(context, listen: false);
      final taskProvider = Provider.of<TaskProvider>(context, listen: false);

      if (mode == _ImportMode.replace) {
        await diaryProvider.clearAll();
        await taskProvider.clearAll();
      }

      int notesAdded = 0;
      int tasksAdded = 0;
      int skipped = 0;

      final rawNotes = data['notes'];
      if (rawNotes is List) {
        for (final item in rawNotes) {
          if (item is! Map<String, dynamic>) { skipped++; continue; }
          final note = _noteFromMap(item);
          if (note == null) { skipped++; continue; }
          await diaryProvider.addNote(note);
          notesAdded++;
        }
      }

      final rawTasks = data['tasks'];
      if (rawTasks is List) {
        for (final item in rawTasks) {
          if (item is! Map<String, dynamic>) { skipped++; continue; }
          final task = _taskFromMap(item);
          if (task == null) { skipped++; continue; }
          await taskProvider.addTask(task);
          tasksAdded++;
        }
      }

      if (context.mounted) {
        final summary = 'Zaimportowano: $notesAdded wpisów, $tasksAdded zadań'
            '${skipped > 0 ? ' (pominięto $skipped nieprawidłowych)' : ''}';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(summary)));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Błąd importu JSON: $e')),
        );
      }
    }
  }

  Future<void> _importCSV(BuildContext context) async {
    try {
      final diaryProvider = Provider.of<DiaryProvider>(context, listen: false);
      final taskProvider = Provider.of<TaskProvider>(context, listen: false);

      FilePickerResult? result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );

      if (result == null) {
        // User canceled
        return;
      }
      bool importedAny = false;

      for (var file in result.files) {
        if (file.path == null) continue;
        final File csvFile = File(file.path!);
        final String fileName = file.name.toLowerCase();
        final String csvString = await csvFile.readAsString();
        List<List<dynamic>> rows = const CsvToListConverter().convert(csvString, eol: '\n');

        if (rows.length < 2) continue; // Header only or empty

        if (fileName.contains('notes')) {
          for (int i = 1; i < rows.length; i++) {
            final row = rows[i];
            if (row.length < 5) continue;
            final note = _noteFromMap({
              'title': row[1].toString(),
              'content': row[2].toString(),
              'date': row[3].toString(),
              'imagePath': row[4]?.toString() == 'null' ? null : row[4]?.toString(),
            });
            if (note == null) continue;
            await diaryProvider.addNote(note);
          }
          importedAny = true;
        } else if (fileName.contains('tasks')) {
          for (int i = 1; i < rows.length; i++) {
            final row = rows[i];
            if (row.length < 5) continue;
            final task = _taskFromMap({
              'title': row[1].toString(),
              'date': row[2].toString(),
              'isCompleted': row[3] == 1 || row[3].toString() == '1',
              'priority': row[4].toString(),
            });
            if (task == null) continue;
            await taskProvider.addTask(task);
          }
          importedAny = true;
        }
      }

      if (context.mounted) {
        if (importedAny) {
           ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Pomyślnie zaimportowano wybrane pliki CSV!')),
          );
        } else {
           ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Nie rozpoznano plików (nazwa musi zawierać "notes" lub "tasks")')),
          );
        }
      }

    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Błąd importu CSV: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight + 60),
        child: Container(
          padding: const EdgeInsets.only(top: 24, left: 16, right: 16, bottom: 16),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF9C27B0), Color(0xFFE91E63)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Text(
                  'Memory Diary & Planner',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Przechowuj wspomnienia, planuj przyszłość',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFAB47BC), Color(0xFFF48FB1)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Eksportuj Twoje Dane',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Utwórz kopię zapasową lub podziel się swoimi wspomnieniami',
                  style: TextStyle(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _ExportOption(
            icon: Icons.download_outlined,
            title: 'Eksportuj do JSON',
            subtitle: 'Zapisz kopię w pamięci urządzenia',
            color: Colors.blue,
            onTap: () => _exportByType(context, 'JSON'),
          ),
          _ExportOption(
            icon: Icons.upload_outlined,
            title: 'Importuj z JSON',
            subtitle: 'Przywróć kopię zapasową',
            color: Colors.orange,
            onTap: () => _importByType(context, 'JSON'),
          ),
          _ExportOption(
            icon: Icons.table_chart_outlined,
            title: 'Eksportuj do CSV',
            subtitle: 'Otwórz w Excelu (notes.csv, tasks.csv)',
            color: Colors.green,
            onTap: () => _exportByType(context, 'CSV'),
          ),
          _ExportOption(
            icon: Icons.upload_file_outlined,
            title: 'Importuj z CSV',
            subtitle: 'Przywróć z plików CSV',
            color: Colors.teal,
            onTap: () => _importByType(context, 'CSV'),
          ),
          _ExportOption(
            icon: Icons.calendar_month_outlined,
            title: 'Eksportuj do ICS',
            subtitle: 'Zaimportuj zadania do kalendarza',
            color: Colors.purple,
            onTap: () => _exportByType(context, 'ICS'),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue[200]!),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.grey[600]),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pliki będą zapisane w folderze aplikacji.',
                    style: TextStyle(
                      color: Colors.grey[800],
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExportOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _ExportOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(icon, color: color, size: 28),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_right_alt, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}

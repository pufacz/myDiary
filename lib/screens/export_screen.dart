import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../providers/diary_provider.dart';
import '../providers/task_provider.dart';
import '../providers/settings_provider.dart';
import '../services/ics_calendar.dart';
import '../services/backup_service.dart';

enum _HandOff { save, share }

class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  /// The save dialog needs the whole file in memory; above this size only the
  /// share sheet is offered.
  static const _maxSaveDialogBytes = 100 * 1024 * 1024;

  final _backup = BackupService();
  bool _busy = false;
  File? _legacyBackup;

  @override
  void initState() {
    super.initState();
    _findLegacyBackup();
  }

  Future<void> _findLegacyBackup() async {
    try {
      final file = await _backup.findLegacyBackup();
      if (mounted) setState(() => _legacyBackup = file);
    } catch (e) {
      debugPrint('Could not look for a legacy backup: $e');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // ---------- handing files to the user ----------

  /// Lets the user pick "Save to…" or the share sheet for [files].
  /// Returns false if they backed out.
  Future<bool> _handOff(List<File> files) async {
    final s = context.read<SettingsProvider>().strings;

    bool canSave = true;
    for (final file in files) {
      if (await file.length() > _maxSaveDialogBytes) canSave = false;
    }
    if (!mounted) return false;

    final choice = await showModalBottomSheet<_HandOff>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (canSave)
              ListTile(
                leading: const Icon(Icons.save_alt),
                title: Text(s.saveTo),
                onTap: () => Navigator.pop(ctx, _HandOff.save),
              ),
            ListTile(
              leading: const Icon(Icons.share),
              title: Text(s.share),
              onTap: () => Navigator.pop(ctx, _HandOff.share),
            ),
          ],
        ),
      ),
    );
    if (choice == null) return false;

    if (choice == _HandOff.save) {
      for (final file in files) {
        final saved = await FilePicker.platform.saveFile(
          fileName: p.basename(file.path),
          bytes: await file.readAsBytes(),
        );
        if (saved == null) return false;
      }
      return true;
    }

    final result = await SharePlus.instance.share(
      ShareParams(files: [for (final file in files) XFile(file.path)]),
    );
    return result.status != ShareResultStatus.dismissed;
  }

  Future<void> _deleteQuietly(Iterable<File> files) async {
    for (final file in files) {
      try {
        await file.delete();
      } on FileSystemException {
        // Temp files; the system clears them eventually.
      }
    }
  }

  // ---------- backup ----------

  Future<void> _createBackup() async {
    final settings = context.read<SettingsProvider>();
    final s = settings.strings;
    setState(() => _busy = true);
    try {
      final backup = await _backup.createBackup();
      try {
        if (!mounted || !await _handOff([backup.file])) return;
      } finally {
        await _deleteQuietly([backup.file]);
      }
      await settings.markBackupDone();
      _showMessage(backup.missingPhotos == 0
          ? s.backupSaved
          : '${s.backupSaved}. ${s.labelMissingPhotos}: ${backup.missingPhotos}');
    } catch (e) {
      _showMessage('${s.errorBackupPrefix}$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickAndRestore() async {
    final s = context.read<SettingsProvider>().strings;
    try {
      // No extension filter: some file providers report a ZIP under a generic
      // type and would grey it out. The content is validated instead.
      final picked = await FilePicker.platform.pickFiles();
      final path = picked?.files.single.path;
      if (path == null) return;
      await _restore(path);
      await FilePicker.platform.clearTemporaryFiles();
    } catch (e) {
      _showMessage('${s.errorBackupPrefix}$e');
    }
  }

  Future<void> _restore(String path) async {
    final s = context.read<SettingsProvider>().strings;
    final diaryProvider = context.read<DiaryProvider>();
    final taskProvider = context.read<TaskProvider>();
    setState(() => _busy = true);
    try {
      final contents = await _backup.readBackup(path);
      if (contents.notes.isEmpty && contents.tasks.isEmpty) {
        _showMessage(s.backupEmpty);
        return;
      }
      if (!mounted) return;
      final mode = await _showRestoreDialog(
        contents,
        currentNotes: diaryProvider.notes.length,
        currentTasks: taskProvider.tasks.length,
      );
      if (mode == null) return;

      final result = await _backup.restore(contents, mode);
      await diaryProvider.loadNotes();
      await taskProvider.loadTasks();
      _showMessage(s.buildImportSummary(
          result.notesAdded, result.tasksAdded, result.alreadyPresent));
    } on BackupException catch (e) {
      _showMessage(switch (e.error) {
        BackupError.notABackup => s.backupNotValid,
        BackupError.newerVersion => s.backupNewerVersion,
      });
    } catch (e) {
      _showMessage('${s.errorBackupPrefix}$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<ImportMode?> _showRestoreDialog(
    BackupContents contents, {
    required int currentNotes,
    required int currentTasks,
  }) {
    final s = context.read<SettingsProvider>().strings;
    final exportedAt = contents.exportedAt;
    final text = StringBuffer()
      ..writeln(exportedAt == null
          ? s.restoreBackupUndated
          : '${s.restoreBackupFrom} '
              '${s.formatShortDate(exportedAt)} ${DateFormat.Hm().format(exportedAt)}')
      ..writeln('• ${s.labelEntries}: ${contents.notes.length}')
      ..writeln('• ${s.labelPhotos}: ${contents.photos}')
      ..writeln('• ${s.tabTasks}: ${contents.tasks.length}');
    if (contents.missingPhotos > 0) {
      text.writeln('• ${s.labelMissingPhotos}: ${contents.missingPhotos}');
    }
    if (contents.skippedRows > 0) {
      text.writeln('• ${s.labelUnreadable}: ${contents.skippedRows}');
    }
    text
      ..writeln()
      ..writeln(s.restoreCurrent)
      ..writeln('• ${s.labelEntries}: $currentNotes')
      ..writeln('• ${s.tabTasks}: $currentTasks')
      ..writeln()
      ..write(s.restoreModesHint);

    return showDialog<ImportMode>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.importDialogTitle),
        content: Text(text.toString()),
        scrollable: true,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ImportMode.merge),
            child: Text(s.importMerge),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ImportMode.replace),
            child: Text(s.importReplace),
          ),
        ],
      ),
    );
  }

  // ---------- CSV ----------

  Future<void> _exportCSV() async {
    final s = context.read<SettingsProvider>().strings;
    final notes = context.read<DiaryProvider>().notes;
    final tasks = context.read<TaskProvider>().tasks;
    setState(() => _busy = true);
    try {
      final notesCsv = const ListToCsvConverter().convert([
        ['id', 'title', 'content', 'date', 'imagePath'],
        for (final note in notes)
          [
            note.id,
            note.title,
            note.content,
            note.date.toIso8601String(),
            note.coverImage?.imagePath ?? '',
          ],
      ]);
      final tasksCsv = const ListToCsvConverter().convert([
        ['id', 'title', 'date', 'isCompleted', 'priority'],
        for (final task in tasks)
          [
            task.id,
            task.title,
            task.date.toIso8601String(),
            task.isCompleted ? 1 : 0,
            task.priority,
          ],
      ]);

      final dir = await getTemporaryDirectory();
      final files = [
        File(p.join(dir.path, 'notes.csv')),
        File(p.join(dir.path, 'tasks.csv')),
      ];
      await files[0].writeAsString(notesCsv);
      await files[1].writeAsString(tasksCsv);
      try {
        if (!mounted || !await _handOff(files)) return;
      } finally {
        await _deleteQuietly(files);
      }
      _showMessage(s.csvSaved);
    } catch (e) {
      _showMessage('${s.errorCSVPrefix}$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ---------- ICS ----------

  Future<void> _exportICS() async {
    final s = context.read<SettingsProvider>().strings;
    final tasks = context.read<TaskProvider>().tasks;
    if (!tasks.any((t) => !t.isCompleted)) {
      _showMessage(s.noTasksToExport);
      return;
    }
    setState(() => _busy = true);
    try {
      final dir = await getTemporaryDirectory();
      final file = File(p.join(dir.path, 'memory-diary-tasks.ics'));
      await file.writeAsString(buildIcsCalendar(tasks, s));
      try {
        if (!mounted || !await _handOff([file])) return;
      } finally {
        await _deleteQuietly([file]);
      }
      _showMessage(s.icsSaved);
    } catch (e) {
      _showMessage('${s.errorICSPrefix}$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final s = settings.strings;
    final gradient = settings.gradientColors;
    final lastBackup = settings.lastBackupAt;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: gradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.exportSectionTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      s.exportSectionSubtitle,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      lastBackup == null
                          ? s.noBackupYet
                          : '${s.lastBackupPrefix}'
                              '${s.formatShortDate(lastBackup)} ${DateFormat.Hm().format(lastBackup)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _ExportOption(
                icon: Icons.download_outlined,
                title: s.backupCreate,
                subtitle: s.backupCreateSub,
                color: Colors.blue,
                onTap: _createBackup,
              ),
              _ExportOption(
                icon: Icons.upload_outlined,
                title: s.backupRestore,
                subtitle: s.backupRestoreSub,
                color: Colors.orange,
                onTap: _pickAndRestore,
              ),
              if (_legacyBackup != null)
                _ExportOption(
                  icon: Icons.history,
                  title: s.backupRestoreLegacy,
                  subtitle: s.backupRestoreLegacySub,
                  color: Colors.teal,
                  onTap: () => _restore(_legacyBackup!.path),
                ),
              _ExportOption(
                icon: Icons.table_chart_outlined,
                title: s.exportCSV,
                subtitle: s.exportCSVSub,
                color: Colors.green,
                onTap: _exportCSV,
              ),
              _ExportOption(
                icon: Icons.calendar_month_outlined,
                title: s.exportICS,
                subtitle: s.exportICSSub,
                color: Colors.purple,
                onTap: _exportICS,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline,
                        color: colors.onSecondaryContainer),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.exportFooter,
                        style: TextStyle(
                          color: colors.onSecondaryContainer,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_busy)
            const Positioned.fill(
              child: AbsorbPointer(
                child: ColoredBox(
                  color: Colors.black26,
                  child: Center(child: CircularProgressIndicator()),
                ),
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
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(icon, color: color, size: 28),
        title: Text(title,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing:
            Icon(Icons.arrow_right_alt,
                color: Theme.of(context).colorScheme.onSurfaceVariant),
        onTap: onTap,
      ),
    );
  }
}

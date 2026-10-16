import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/note.dart';
import '../models/task.dart';
import '../providers/diary_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/task_provider.dart';
import '../services/photo_storage.dart';

/// Shown in place of a photo whose file can no longer be found.
class MissingPhotoPlaceholder extends StatelessWidget {
  final double? height;
  const MissingPhotoPlaceholder({super.key, this.height = 56});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      height: height,
      width: double.infinity,
      color: colors.surfaceContainerHighest,
      child: Icon(Icons.broken_image_outlined, color: colors.onSurfaceVariant),
    );
  }
}

/// A stored photo, decoded at roughly the size it is shown rather than at
/// full camera resolution.
class NotePhoto extends StatelessWidget {
  final String imagePath;
  final double? height;
  final double? width;

  /// Logical width the image is decoded for; defaults to [width] or the
  /// screen width.
  final double? decodeWidth;
  final BoxFit fit;

  const NotePhoto(
    this.imagePath, {
    super.key,
    this.height,
    this.width,
    this.decodeWidth,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final logical = decodeWidth ?? width ?? media.size.width;
    return Image.file(
      PhotoStorage.instance.fileFor(imagePath),
      height: height,
      width: width,
      fit: fit,
      cacheWidth: (logical * media.devicePixelRatio).round(),
      errorBuilder: (context, error, _) => MissingPhotoPlaceholder(
          height: height == null || height! > 56 ? 56 : height),
    );
  }
}

Color priorityColor(TaskPriority priority) => switch (priority) {
      TaskPriority.high => Colors.red,
      TaskPriority.medium => Colors.amber.shade700,
      TaskPriority.low => Colors.green,
    };

const _undoDuration = Duration(seconds: 5);

/// Deletes [note] at once and offers to undo it. The photo files are only
/// removed once the chance to undo has passed.
Future<void> deleteNoteWithUndo(BuildContext context, Note note) async {
  final provider = context.read<DiaryProvider>();
  final s = context.read<SettingsProvider>().strings;
  final messenger = ScaffoldMessenger.of(context);
  final removed = await provider.removeNote(note.id!);
  if (removed == null) return;
  messenger.hideCurrentSnackBar();
  final reason = await messenger
      .showSnackBar(SnackBar(
        content: Text(s.entryDeleted),
        duration: _undoDuration,
        persist: false,
        action: SnackBarAction(
          label: s.undo,
          onPressed: () => provider.restoreNote(removed),
        ),
      ))
      .closed;
  if (reason != SnackBarClosedReason.action) {
    await provider.discardPhotos(removed);
  }
}

/// Deletes [task] at once and offers to undo it.
Future<void> deleteTaskWithUndo(BuildContext context, Task task) async {
  final provider = context.read<TaskProvider>();
  final s = context.read<SettingsProvider>().strings;
  final messenger = ScaffoldMessenger.of(context);
  final removed = await provider.deleteTask(task.id!);
  if (removed == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(
    content: Text(s.taskDeleted),
    duration: _undoDuration,
    persist: false,
    action: SnackBarAction(
      label: s.undo,
      onPressed: () => provider.restoreTask(removed),
    ),
  ));
}

/// Ticks [task] off and offers to undo it.
Future<void> completeTaskWithUndo(BuildContext context, Task task) async {
  final provider = context.read<TaskProvider>();
  final s = context.read<SettingsProvider>().strings;
  final messenger = ScaffoldMessenger.of(context);
  await provider.updateTask(task.copyWith(isCompleted: true));
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(
    content: Text(s.taskCompleted),
    duration: _undoDuration,
    persist: false,
    action: SnackBarAction(
      label: s.undo,
      onPressed: () => provider.updateTask(task.copyWith(isCompleted: false)),
    ),
  ));
}

/// The gradient app bar background used on every screen.
class GradientAppBarBackground extends StatelessWidget {
  const GradientAppBarBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final gradient = context.watch<SettingsProvider>().gradientColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }
}

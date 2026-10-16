import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/diary_provider.dart';
import '../providers/task_provider.dart';
import '../providers/settings_provider.dart';
import '../models/note.dart';
import '../models/task.dart';
import '../models/task_groups.dart';
import 'add_edit_note_screen.dart';
import 'note_view_screen.dart';
import 'shared_widgets.dart';

class DiaryScreen extends StatelessWidget {
  final VoidCallback onNavigateToTasks;

  const DiaryScreen({super.key, required this.onNavigateToTasks});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>().strings;

    return Scaffold(
      body: Column(
        children: [
          Consumer<TaskProvider>(
            builder: (context, taskProvider, _) {
              final tasks = TaskGroups.importantSoon(
                  taskProvider.tasks, DateTime.now());
              if (tasks.isEmpty) return const SizedBox.shrink();
              return _UpcomingTasksBanner(
                tasks: tasks,
                onTap: onNavigateToTasks,
              );
            },
          ),
          Expanded(
            child: Consumer<DiaryProvider>(
              builder: (context, provider, child) {
                if (provider.notes.isEmpty) {
                  return Center(child: Text(s.diaryEmpty));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: provider.notes.length,
                  itemBuilder: (context, index) {
                    final note = provider.notes[index];
                    return DiaryEntryCard(note: note);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddEditNoteScreen()),
          );
        },
        backgroundColor: context.read<SettingsProvider>().gradientColors[0],
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Upcoming tasks banner
// ---------------------------------------------------------------------------

class _UpcomingTasksBanner extends StatelessWidget {
  final List<Task> tasks;
  final VoidCallback onTap;

  const _UpcomingTasksBanner({required this.tasks, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>().strings;
    final colors = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      decoration: BoxDecoration(
        color: colors.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
              child: Row(
                children: [
                  Icon(Icons.push_pin_rounded,
                      size: 15, color: colors.onTertiaryContainer),
                  const SizedBox(width: 6),
                  Text(
                    s.importantTasks,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: colors.onTertiaryContainer,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    s.goToTasks,
                    style: TextStyle(
                        fontSize: 11, color: colors.onTertiaryContainer),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.arrow_forward_ios_rounded,
                      size: 12, color: colors.onTertiaryContainer),
                ],
              ),
            ),
          ),
          Divider(
              height: 1,
              color: colors.onTertiaryContainer.withValues(alpha: 0.2)),
          ...tasks.map((task) => _TaskRow(task: task)),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  final Task task;

  const _TaskRow({required this.task});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>().strings;
    final colors = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final overdue = TaskGroups.isOverdue(task, now);
    final today = DateUtils.isSameDay(task.date, now);

    final (label, background, foreground) = overdue
        ? (s.tasksOverdue, colors.error, colors.onError)
        : today
            ? (s.today, colors.primary, colors.onPrimary)
            : (s.tomorrow, colors.secondaryContainer,
                colors.onSecondaryContainer);

    return Padding(
      padding: const EdgeInsets.only(left: 2, right: 14),
      child: Row(
        children: [
          Checkbox(
            value: false,
            visualDensity: VisualDensity.compact,
            onChanged: (_) => completeTaskWithUndo(context, task),
          ),
          Expanded(
            child: Text(
              task.title,
              style: TextStyle(
                  fontSize: 13, color: colors.onTertiaryContainer),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Diary entry card
// ---------------------------------------------------------------------------

class DiaryEntryCard extends StatelessWidget {
  final Note note;

  const DiaryEntryCard({super.key, required this.note});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final s = settings.strings;
    final colors = Theme.of(context).colorScheme;
    final cover = note.coverImage;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => NoteViewScreen(note: note)),
        ),
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (cover != null)
              NotePhoto(cover.imagePath,
                  height: 120, width: double.infinity),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          note.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (note.images.length > 1) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: settings.gradientColors[0],
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${note.images.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                      IconButton(
                        icon: Icon(Icons.delete_outline,
                            color: colors.error, size: 20),
                        tooltip: s.delete,
                        onPressed: () => deleteNoteWithUndo(context, note),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.formatShortDate(note.date),
                    style: TextStyle(
                        color: colors.onSurfaceVariant, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    note.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

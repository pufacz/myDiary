import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/diary_provider.dart';
import '../providers/task_provider.dart';
import '../providers/settings_provider.dart';
import '../models/note.dart';
import '../models/task.dart';
import 'add_edit_note_screen.dart';

class DiaryScreen extends StatelessWidget {
  final VoidCallback onNavigateToTasks;

  const DiaryScreen({super.key, required this.onNavigateToTasks});

  static List<Task> _upcomingHighPriorityTasks(List<Task> all) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    return all.where((t) {
      if (t.isCompleted || t.priority != 'Ważne') return false;
      final d = DateTime(t.date.year, t.date.month, t.date.day);
      return d == today || d == tomorrow;
    }).toList()
      ..sort((a, b) {
        final da = DateTime(a.date.year, a.date.month, a.date.day);
        final db = DateTime(b.date.year, b.date.month, b.date.day);
        if (da != db) return da.compareTo(db);
        return a.title.compareTo(b.title);
      });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>().strings;

    return Scaffold(
      body: Column(
        children: [
          Consumer<TaskProvider>(
            builder: (context, taskProvider, _) {
              final tasks = _upcomingHighPriorityTasks(taskProvider.tasks);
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

  static bool _isToday(Task task) {
    final now = DateTime.now();
    return task.date.year == now.year &&
        task.date.month == now.month &&
        task.date.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>().strings;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        decoration: BoxDecoration(
          color: Colors.amber.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.amber.shade300),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
              child: Row(
                children: [
                  Icon(Icons.push_pin_rounded,
                      size: 15, color: Colors.amber[800]),
                  const SizedBox(width: 6),
                  Text(
                    s.importantTasks,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Colors.amber[900],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    s.goToTasks,
                    style: TextStyle(fontSize: 11, color: Colors.amber[700]),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.arrow_forward_ios_rounded,
                      size: 12, color: Colors.amber[700]),
                ],
              ),
            ),
            Divider(height: 1, color: Colors.amber.shade200),
            ...tasks.map((task) =>
                _TaskRow(task: task, isToday: _isToday(task))),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  final Task task;
  final bool isToday;

  const _TaskRow({required this.task, required this.isToday});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>().strings;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      child: Row(
        children: [
          Icon(Icons.circle, size: 6, color: Colors.orange.shade600),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              task.title,
              style: const TextStyle(fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: isToday
                  ? Colors.orange.shade100
                  : Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isToday
                    ? Colors.orange.shade300
                    : Colors.blue.shade200,
              ),
            ),
            child: Text(
              isToday ? s.today : s.tomorrow,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: isToday
                    ? Colors.orange.shade800
                    : Colors.blue.shade700,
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
    final s = context.watch<SettingsProvider>().strings;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddEditNoteScreen(note: note),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (note.coverImagePath != null)
              Image.file(
                File(note.coverImagePath!),
                height: 120,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, _) =>
                    const SizedBox.shrink(),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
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
                                  color: context
                                      .read<SettingsProvider>()
                                      .gradientColors[0],
                                  borderRadius:
                                      BorderRadius.circular(10),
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
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline,
                            color: Colors.red[300], size: 20),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(s.deleteEntryTitle),
                              content: Text(s.deleteEntryMessage),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: Text(s.cancel),
                                ),
                                TextButton(
                                  onPressed: () {
                                    Provider.of<DiaryProvider>(context,
                                            listen: false)
                                        .deleteNote(note.id!);
                                    Navigator.pop(ctx);
                                  },
                                  child: Text(s.delete,
                                      style: const TextStyle(
                                          color: Colors.red)),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('yyyy-MM-dd').format(note.date),
                    style:
                        TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    note.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey[800]),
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

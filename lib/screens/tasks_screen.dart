import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/task_provider.dart';
import '../providers/settings_provider.dart';
import '../models/task.dart';
import '../models/task_groups.dart';
import 'add_edit_task_screen.dart';
import 'shared_widgets.dart';

class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final s = settings.strings;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: Consumer<TaskProvider>(
        builder: (context, provider, child) {
          if (provider.tasks.isEmpty) {
            return Center(child: Text(s.tasksEmpty));
          }
          final groups = TaskGroups.of(provider.tasks, DateTime.now());
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
            children: [
              if (groups.overdue.isNotEmpty) ...[
                _SectionHeader(
                    title: s.tasksOverdue,
                    count: groups.overdue.length,
                    color: colors.error),
                ...groups.overdue.map((t) => TaskCard(task: t, overdue: true)),
              ],
              if (groups.today.isNotEmpty) ...[
                _SectionHeader(title: s.today, count: groups.today.length),
                ...groups.today.map((t) => TaskCard(task: t)),
              ],
              if (groups.upcoming.isNotEmpty) ...[
                _SectionHeader(
                    title: s.tasksUpcoming, count: groups.upcoming.length),
                ...groups.upcoming.map((t) => TaskCard(task: t)),
              ],
              if (groups.done.isNotEmpty)
                Theme(
                  // No divider lines around the expansion tile.
                  data: Theme.of(context)
                      .copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 4),
                    childrenPadding: EdgeInsets.zero,
                    title: _SectionHeader(
                        title: s.tasksDone, count: groups.done.length),
                    children:
                        groups.done.map((t) => TaskCard(task: t)).toList(),
                  ),
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
                builder: (context) => const AddEditTaskScreen()),
          );
        },
        backgroundColor: settings.gradientColors[0],
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;
  final Color? color;

  const _SectionHeader({required this.title, required this.count, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
      child: Text(
        '$title · $count',
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: c),
      ),
    );
  }
}

class TaskCard extends StatelessWidget {
  final Task task;
  final bool overdue;

  const TaskCard({super.key, required this.task, this.overdue = false});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>().strings;
    final colors = Theme.of(context).colorScheme;
    final accent = priorityColor(task.priority);
    final reminderAt = task.reminderAt;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border(
          left: BorderSide(color: accent, width: 4),
        ),
      ),
      child: ListTile(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddEditTaskScreen(task: task),
            ),
          );
        },
        leading: Checkbox(
          value: task.isCompleted,
          onChanged: (val) => context
              .read<TaskProvider>()
              .updateTask(task.copyWith(isCompleted: val ?? false)),
          activeColor: accent,
        ),
        title: Text(
          task.title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            decoration:
                task.isCompleted ? TextDecoration.lineThrough : null,
            color: task.isCompleted ? colors.onSurfaceVariant : null,
          ),
        ),
        subtitle: Text.rich(
          TextSpan(children: [
            TextSpan(
              text: s.formatShortDate(task.date),
              style: overdue
                  ? TextStyle(
                      color: colors.error, fontWeight: FontWeight.bold)
                  : null,
            ),
            if (reminderAt != null && !task.isCompleted) ...[
              const TextSpan(text: '  '),
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Icon(Icons.notifications_outlined,
                    size: 14, color: colors.onSurfaceVariant),
              ),
              TextSpan(
                  text: ' ${MaterialLocalizations.of(context).formatTimeOfDay(
                      TimeOfDay.fromDateTime(reminderAt))}'),
            ],
          ]),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                s.translatePriority(task.priority),
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 20),
              tooltip: s.delete,
              onPressed: () => deleteTaskWithUndo(context, task),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../providers/settings_provider.dart';
import '../services/notification_service.dart';
import 'shared_widgets.dart';

class AddEditTaskScreen extends StatefulWidget {
  final Task? task;

  const AddEditTaskScreen({super.key, this.task});

  @override
  State<AddEditTaskScreen> createState() => _AddEditTaskScreenState();
}

class _AddEditTaskScreenState extends State<AddEditTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  DateTime _selectedDate = DateTime.now();
  TaskPriority _priority = TaskPriority.medium;

  /// Time of day on the due date; null means no reminder.
  TimeOfDay? _reminderTime;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController =
        TextEditingController(text: widget.task?.title ?? '');
    final task = widget.task;
    if (task != null) {
      _selectedDate = task.date;
      _priority = task.priority;
      final reminderAt = task.reminderAt;
      if (reminderAt != null) _reminderTime = TimeOfDay.fromDateTime(reminderAt);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  DateTime? get _reminderAt {
    final time = _reminderTime;
    if (time == null) return null;
    return DateTime(_selectedDate.year, _selectedDate.month,
        _selectedDate.day, time.hour, time.minute);
  }

  Future<void> _saveTask() async {
    if (_isSaving) return;
    if (_formKey.currentState!.validate()) {
      setState(() => _isSaving = true);
      final task = Task(
        id: widget.task?.id,
        uuid: widget.task?.uuid,
        title: _titleController.text,
        date: _selectedDate,
        isCompleted: widget.task?.isCompleted ?? false,
        priority: _priority,
        reminderAt: _reminderAt,
      );

      final provider = Provider.of<TaskProvider>(context, listen: false);
      try {
        if (widget.task == null) {
          await provider.addTask(task);
        } else {
          await provider.updateTask(task);
        }
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }

      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickReminder() async {
    final s = context.read<SettingsProvider>().strings;
    final messenger = ScaffoldMessenger.of(context);
    final time = await showTimePicker(
      context: context,
      initialTime: _reminderTime ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (time == null || !mounted) return;
    setState(() => _reminderTime = time);

    if (_reminderAt!.isBefore(DateTime.now())) {
      messenger.showSnackBar(SnackBar(content: Text(s.reminderInPast)));
      return;
    }
    // Android 13+ asks the first time; afterwards this just reports the state.
    final allowed = await NotificationService.instance.requestPermission();
    if (!allowed) {
      messenger.showSnackBar(SnackBar(content: Text(s.notificationsBlocked)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final s = settings.strings;
    final gradient = settings.gradientColors;
    final reminderTime = _reminderTime;

    return Scaffold(
      appBar: AppBar(
        title:
            Text(widget.task == null ? s.newTaskTitle : s.editTaskTitle),
        flexibleSpace: const GradientAppBarBackground(),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: s.taskTitleLabel,
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return s.taskFormErrorTitle;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${s.taskDateLabel}: ${s.formatLongDate(_selectedDate)}',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _selectDate(context),
                    icon: const Icon(Icons.calendar_today),
                    label: Text(s.changeDate),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.notifications_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${s.reminderLabel}: ${reminderTime == null ? s.reminderNone : MaterialLocalizations.of(context).formatTimeOfDay(reminderTime)}',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                  if (reminderTime != null)
                    IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: s.removeReminder,
                      onPressed: () => setState(() => _reminderTime = null),
                    ),
                  TextButton.icon(
                    onPressed: _pickReminder,
                    icon: const Icon(Icons.schedule),
                    label: Text(s.setReminder),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<TaskPriority>(
                initialValue: _priority,
                decoration: InputDecoration(
                  labelText: s.taskPriorityLabel,
                  border: const OutlineInputBorder(),
                ),
                items: TaskPriority.values
                    .map((p) => DropdownMenuItem<TaskPriority>(
                          value: p,
                          child: Text(s.translatePriority(p)),
                        ))
                    .toList(),
                onChanged: (newValue) {
                  if (newValue != null) setState(() => _priority = newValue);
                },
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isSaving ? null : _saveTask,
                style: ElevatedButton.styleFrom(
                  backgroundColor: gradient[0],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text(s.save),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

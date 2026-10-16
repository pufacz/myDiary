import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:memory_diary/l10n/app_strings.dart';
import 'package:memory_diary/models/task.dart';
import 'package:memory_diary/models/task_groups.dart';
import 'package:memory_diary/providers/task_provider.dart';
import 'package:memory_diary/services/ics_calendar.dart';
import 'package:memory_diary/services/notification_service.dart';

import 'test_env.dart';

class _FakeReminders implements ReminderScheduler {
  final log = <String>[];

  @override
  Future<void> schedule(Task task) async => log.add('schedule ${task.title}');

  @override
  Future<void> cancel(int taskId) async => log.add('cancel $taskId');

  @override
  Future<void> rescheduleAll(Iterable<Task> tasks) async =>
      log.add('all ${tasks.map((t) => t.title).join(',')}');
}

Task _task(String title, DateTime date,
        {bool done = false,
        TaskPriority priority = TaskPriority.medium,
        DateTime? reminderAt,
        int? id}) =>
    Task(
      id: id,
      title: title,
      date: date,
      isCompleted: done,
      priority: priority,
      reminderAt: reminderAt,
    );

void main() {
  final now = DateTime(2026, 10, 14, 15, 0);
  final today = DateTime(2026, 10, 14);
  final yesterday = DateTime(2026, 10, 13);
  final tomorrow = DateTime(2026, 10, 15);
  final nextWeek = DateTime(2026, 10, 21);

  group('TaskGroups', () {
    test('splits into overdue, today, upcoming and done', () {
      final groups = TaskGroups.of([
        _task('late', yesterday),
        _task('now low', today, priority: TaskPriority.low),
        _task('now high', today.add(const Duration(hours: 9)),
            priority: TaskPriority.high),
        _task('soon', tomorrow),
        _task('later', nextWeek),
        _task('done old', yesterday, done: true),
        _task('done new', nextWeek, done: true),
      ], now);

      expect(groups.overdue.map((t) => t.title), ['late']);
      // Same day: by priority, not by the time stored in the date.
      expect(groups.today.map((t) => t.title), ['now high', 'now low']);
      expect(groups.upcoming.map((t) => t.title), ['soon', 'later']);
      expect(groups.done.map((t) => t.title), ['done new', 'done old']);
    });

    test('the banner keeps important tasks that are overdue', () {
      final tasks = [
        _task('missed', yesterday, priority: TaskPriority.high),
        _task('today', today, priority: TaskPriority.high),
        _task('tomorrow', tomorrow, priority: TaskPriority.high),
        _task('next week', nextWeek, priority: TaskPriority.high),
        _task('not important', today),
        _task('done', yesterday, priority: TaskPriority.high, done: true),
      ];
      expect(TaskGroups.importantSoon(tasks, now).map((t) => t.title),
          ['missed', 'today', 'tomorrow']);
      expect(TaskGroups.isOverdue(tasks[0], now), isTrue);
      expect(TaskGroups.isOverdue(tasks[1], now), isFalse);
    });
  });

  test('needsReminder only for open tasks with a future reminder', () {
    final future = now.add(const Duration(hours: 1));
    final past = now.subtract(const Duration(minutes: 1));
    expect(needsReminder(_task('a', today, reminderAt: future, id: 1), now),
        isTrue);
    expect(needsReminder(_task('b', today, reminderAt: past, id: 1), now),
        isFalse);
    expect(
        needsReminder(
            _task('c', today, reminderAt: future, id: 1, done: true), now),
        isFalse);
    expect(needsReminder(_task('d', today, id: 1), now), isFalse);
    expect(needsReminder(_task('e', today, reminderAt: future), now),
        isFalse, reason: 'not saved yet, so there is no notification id');
  });

  group('ICS', () {
    setUpAll(() => initializeDateFormatting());
    final s = AppStrings.of(AppLanguage.polish);

    test('writes valid all-day events for open tasks only', () {
      final open = _task('Dentysta; godz. 9, gabinet 2', DateTime(2026, 12, 31),
          priority: TaskPriority.high,
          reminderAt: DateTime.utc(2026, 12, 31, 7, 30).toLocal());
      final done = _task('Zrobione', today, done: true);
      final ics = buildIcsCalendar([open, done], s,
          now: DateTime.utc(2026, 10, 14, 12, 0, 5));

      expect(ics, endsWith('\r\n'));
      expect(ics.replaceAll('\r\n', '').contains('\n'), isFalse,
          reason: 'every line ends with CRLF');
      final unfolded = ics.replaceAll('\r\n ', '');
      final lines = unfolded.split('\r\n');
      expect(lines.first, 'BEGIN:VCALENDAR');
      expect(lines.where((l) => l == 'BEGIN:VEVENT'), hasLength(1));
      expect(lines, contains('UID:${open.uuid}@memory-diary'));
      expect(lines, contains('DTSTAMP:20261014T120005Z'));
      // DTEND is the next day, across a year boundary here.
      expect(lines, contains('DTSTART;VALUE=DATE:20261231'));
      expect(lines, contains('DTEND;VALUE=DATE:20270101'));
      expect(lines, contains(r'SUMMARY:Dentysta\; godz. 9\, gabinet 2'));
      expect(lines, contains('DESCRIPTION:Priorytet: Ważne'));
      expect(lines, contains('TRIGGER;VALUE=DATE-TIME:20261231T073000Z'));
      expect(unfolded, isNot(contains('Zrobione')));
      expect(unfolded, isNot(contains('STATUS:')));
    });

    test('folds long lines at 75 octets without splitting characters', () {
      final title = 'Zażółć gęślą jaźń ' * 10;
      final ics = buildIcsCalendar([_task(title, today)], s, now: now);
      for (final line in ics.split('\r\n')) {
        expect(utf8Length(line), lessThanOrEqualTo(75));
      }
      expect(ics.replaceAll('\r\n ', ''), contains('SUMMARY:${title.trim()}'));
    });
  });

  group('TaskProvider reminders', () {
    final env = TestEnv();
    setUp(env.setUp);
    tearDown(env.tearDown);

    test('schedule on save, cancel on delete, all on load', () async {
      final reminders = _FakeReminders();
      final provider = TaskProvider(reminders: reminders);
      final task = _task('Call mum', tomorrow,
          reminderAt: tomorrow.add(const Duration(hours: 18)));
      await provider.addTask(task);
      await provider.updateTask(task.copyWith(isCompleted: true));
      final removed = await provider.deleteTask(task.id!);
      expect(removed?.uuid, task.uuid);
      await provider.restoreTask(removed!);
      await TaskProvider(reminders: reminders).loadTasks();

      expect(reminders.log, [
        'schedule Call mum',
        'schedule Call mum',
        'cancel ${task.id}',
        'schedule Call mum',
        'all Call mum',
      ]);
      expect(provider.tasks.single.uuid, task.uuid);
      expect(provider.tasks.single.reminderAt, task.reminderAt);
    });

    test('a reminder failure does not stop the task being saved', () async {
      final provider = TaskProvider(reminders: _FailingReminders());
      await provider.addTask(_task('Still saved', tomorrow));
      expect(provider.tasks.single.id, isNotNull);
    });
  });
}

int utf8Length(String s) => const Utf8Encoder().convert(s).length;

class _FailingReminders implements ReminderScheduler {
  @override
  Future<void> schedule(Task task) => Future.error(StateError('no plugin'));
  @override
  Future<void> cancel(int taskId) => Future.error(StateError('no plugin'));
  @override
  Future<void> rescheduleAll(Iterable<Task> tasks) =>
      Future.error(StateError('no plugin'));
}

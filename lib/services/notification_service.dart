import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../l10n/app_strings.dart';
import '../models/task.dart';

/// What [TaskProvider] needs from the reminder system. Lets tests run
/// without the notification plugin.
abstract class ReminderScheduler {
  /// Replaces any pending reminder for [task] with its current one.
  Future<void> schedule(Task task);
  Future<void> cancel(int taskId);

  /// Makes the pending reminders match [tasks] exactly.
  Future<void> rescheduleAll(Iterable<Task> tasks);
}

/// Whether [task] should have a pending notification at [now].
bool needsReminder(Task task, DateTime now) {
  final at = task.reminderAt;
  return task.id != null && !task.isCompleted && at != null && at.isAfter(now);
}

/// Task reminders as local notifications. The notification id is the task id.
///
/// Scheduling is inexact, so a reminder can arrive a few minutes late; in
/// exchange the app needs no exact-alarm permission. The plugin's boot
/// receiver restores pending reminders after a reboot.
class NotificationService implements ReminderScheduler {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const _channelId = 'task_reminders';

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// Language for notification text and the channel name.
  AppStrings strings = AppStrings.of(AppLanguage.polish);

  /// Until this completes, every call is a no-op.
  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (e) {
      // Reminders would fire at the right UTC instant but tz.local stays UTC.
      debugPrint('Could not read the device time zone: $e');
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
    );
    _ready = true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  /// Asks for the notification permission (Android 13+) if it is not
  /// granted yet. Returns whether notifications can be shown.
  Future<bool> requestPermission() async {
    final android = _android;
    if (!_ready || android == null) return true;
    if (await android.areNotificationsEnabled() == true) return true;
    return await android.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> schedule(Task task) async {
    final id = task.id;
    if (!_ready || id == null) return;
    await _plugin.cancel(id: id);
    if (!needsReminder(task, DateTime.now())) return;
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.from(task.reminderAt!, tz.local),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          strings.notificationChannelName,
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: task.title,
      body: '${strings.taskDateLabel}: ${strings.formatLongDate(task.date)}',
    );
  }

  @override
  Future<void> cancel(int taskId) async {
    if (!_ready) return;
    await _plugin.cancel(id: taskId);
  }

  @override
  Future<void> rescheduleAll(Iterable<Task> tasks) async {
    if (!_ready) return;
    await _plugin.cancelAll();
    final now = DateTime.now();
    for (final task in tasks) {
      if (needsReminder(task, now)) await schedule(task);
    }
  }
}

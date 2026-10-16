import 'dart:convert';

import '../l10n/app_strings.dart';
import '../models/task.dart';

/// An iCalendar (RFC 5545) file with each open task as an all-day event on
/// its due date. A task with a reminder gets an alarm at that time.
/// Completed tasks are left out.
String buildIcsCalendar(Iterable<Task> tasks, AppStrings s, {DateTime? now}) {
  final stamp = _utc(now ?? DateTime.now());
  final lines = <String>[
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Memory Diary//Tasks//EN',
    'CALSCALE:GREGORIAN',
    'METHOD:PUBLISH',
  ];
  for (final task in tasks.where((t) => !t.isCompleted)) {
    final day = DateTime(task.date.year, task.date.month, task.date.day);
    final summary = _text(task.title);
    lines.addAll([
      'BEGIN:VEVENT',
      'UID:${task.uuid}@memory-diary',
      'DTSTAMP:$stamp',
      'DTSTART;VALUE=DATE:${_date(day)}',
      // DTEND is exclusive: an all-day event ends on the next day.
      'DTEND;VALUE=DATE:${_date(DateTime(day.year, day.month, day.day + 1))}',
      'SUMMARY:$summary',
      'DESCRIPTION:${_text('${s.taskPriorityLabel}: '
          '${s.translatePriority(task.priority)}')}',
    ]);
    final reminderAt = task.reminderAt;
    if (reminderAt != null) {
      lines.addAll([
        'BEGIN:VALARM',
        'ACTION:DISPLAY',
        'DESCRIPTION:$summary',
        'TRIGGER;VALUE=DATE-TIME:${_utc(reminderAt)}',
        'END:VALARM',
      ]);
    }
    lines.add('END:VEVENT');
  }
  lines.add('END:VCALENDAR');
  return '${lines.map(_fold).join('\r\n')}\r\n';
}

String _two(int n) => n.toString().padLeft(2, '0');

String _date(DateTime d) => '${d.year}${_two(d.month)}${_two(d.day)}';

String _utc(DateTime d) {
  final u = d.toUtc();
  return '${_date(u)}T${_two(u.hour)}${_two(u.minute)}${_two(u.second)}Z';
}

/// Escapes a TEXT value.
String _text(String value) => value
    .replaceAll('\\', '\\\\')
    .replaceAll(';', '\\;')
    .replaceAll(',', '\\,')
    .replaceAll('\r\n', '\\n')
    .replaceAll('\n', '\\n')
    .replaceAll('\r', '');

/// Splits a content line into chunks of at most 75 octets, continuation
/// lines starting with a space, without cutting a UTF-8 character in two.
String _fold(String line) {
  if (utf8.encode(line).length <= 75) return line;
  final parts = <String>[];
  final current = StringBuffer();
  var octets = 0;
  var limit = 75;
  for (final rune in line.runes) {
    final char = String.fromCharCode(rune);
    final size = utf8.encode(char).length;
    if (octets + size > limit) {
      parts.add(current.toString());
      current.clear();
      octets = 0;
      limit = 74; // the leading space counts
    }
    current.write(char);
    octets += size;
  }
  parts.add(current.toString());
  return parts.join('\r\n ');
}

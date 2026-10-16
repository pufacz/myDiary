import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:memory_diary/main.dart';
import 'package:memory_diary/models/note.dart';
import 'package:memory_diary/models/task.dart';
import 'package:memory_diary/providers/diary_provider.dart';
import 'package:memory_diary/providers/settings_provider.dart';
import 'package:memory_diary/providers/task_provider.dart';
import 'package:memory_diary/screens/add_edit_note_screen.dart';
import 'package:memory_diary/screens/add_edit_task_screen.dart';
import 'package:memory_diary/screens/main_screen.dart';
import 'package:memory_diary/screens/note_view_screen.dart';
import 'package:memory_diary/screens/tasks_screen.dart';
import 'package:memory_diary/services/ai_service.dart';
import 'package:memory_diary/services/notification_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_env.dart';

class _NoReminders implements ReminderScheduler {
  @override
  Future<void> schedule(Task task) async {}
  @override
  Future<void> cancel(int taskId) async {}
  @override
  Future<void> rescheduleAll(Iterable<Task> tasks) async {}
}

Widget _providers(Widget child, {TaskProvider? tasks}) => MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        Provider<AIService>(create: (_) => AIService()),
        ChangeNotifierProvider(create: (_) => DiaryProvider()),
        ChangeNotifierProvider(
            create: (_) => tasks ?? TaskProvider(reminders: _NoReminders())),
      ],
      child: child,
    );

/// [home] inside a Polish MaterialApp, as the real app configures it.
Widget _app(Widget home, {TaskProvider? tasks}) => _providers(
      MaterialApp(
        home: home,
        locale: const Locale('pl'),
        supportedLocales: const [Locale('pl'), Locale('en'), Locale('es')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
      ),
      tasks: tasks,
    );

/// A button that opens [screen], so popping it can be observed.
Widget _launcher(Widget screen) => Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => screen)),
          child: const Text('open'),
        ),
      ),
    );

void main() {
  setUpAll(() => initializeDateFormatting());
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('the export tab offers ZIP backup and restore, not CSV import',
      (tester) async {
    await tester.pumpWidget(_app(const MainScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Eksport'));
    await tester.pumpAndSettle();

    expect(find.text('Utwórz kopię zapasową'), findsOneWidget);
    expect(find.text('Przywróć kopię zapasową'), findsOneWidget);
    expect(find.text('Nie utworzono jeszcze kopii zapasowej'), findsOneWidget);
    expect(find.text('Eksportuj do CSV'), findsOneWidget);
    expect(find.text('Importuj z CSV'), findsNothing);
  });

  testWidgets('the editors open empty and the date picker speaks Polish',
      (tester) async {
    await tester.pumpWidget(_app(const AddEditNoteScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Nowy Wpis'), findsOneWidget);
    expect(find.text('Dodaj zdjęcia'), findsOneWidget);

    await tester.pumpWidget(_app(const AddEditTaskScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Nowe Zadanie'), findsOneWidget);
    expect(find.text('Średnie'), findsOneWidget);
    expect(find.text('Przypomnienie: Brak'), findsOneWidget);

    await tester.tap(find.text('Zmień datę'));
    await tester.pumpAndSettle();
    expect(find.text('Anuluj'), findsOneWidget);
  });

  // The back button's tooltip is localised, so tester.pageBack() (which looks
  // for 'Back') does not apply.
  testWidgets('leaving the editor with changes asks first', (tester) async {
    await tester.pumpWidget(_app(_launcher(const AddEditNoteScreen())));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // Untouched: back just closes.
    await tester.tap(find.byTooltip('Wstecz'));
    await tester.pumpAndSettle();
    expect(find.text('Nowy Wpis'), findsNothing);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Half a thought');
    await tester.tap(find.byTooltip('Wstecz'));
    await tester.pumpAndSettle();
    expect(find.text('Odrzucić zmiany?'), findsOneWidget);

    await tester.tap(find.text('Edytuj dalej'));
    await tester.pumpAndSettle();
    expect(find.text('Half a thought'), findsOneWidget);

    await tester.tap(find.byTooltip('Wstecz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Odrzuć'));
    await tester.pumpAndSettle();
    expect(find.text('Nowy Wpis'), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('an entry opens read-only, with editing one tap away',
      (tester) async {
    final note = Note(
      title: 'Nad morzem',
      content: 'Cały dzień na plaży.',
      date: DateTime(2026, 10, 14),
    );
    await tester.pumpWidget(_app(NoteViewScreen(note: note)));
    await tester.pumpAndSettle();

    expect(find.text('środa, 14 października 2026'), findsOneWidget);
    expect(find.text('Nad morzem'), findsOneWidget);
    expect(find.text('Cały dzień na plaży.'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);

    await tester.tap(find.byTooltip('Edytuj Wpis'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsWidgets);
  });

  testWidgets('the task list is split into sections', (tester) async {
    final env = TestEnv();
    await tester.runAsync(env.setUp);
    addTearDown(() => tester.runAsync(env.tearDown));
    final tasks = TaskProvider(reminders: _NoReminders());
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    await tester.runAsync(() async {
      await tasks.addTask(Task(
          title: 'Missed',
          date: today.subtract(const Duration(days: 3)),
          isCompleted: false));
      await tasks.addTask(Task(title: 'Now', date: today, isCompleted: false));
      await tasks.addTask(Task(
          title: 'Later',
          date: today.add(const Duration(days: 3)),
          isCompleted: false));
      await tasks.addTask(Task(title: 'Finished', date: today, isCompleted: true));
    });

    await tester.pumpWidget(_app(const TasksScreen(), tasks: tasks));
    await tester.pumpAndSettle();
    expect(find.text('Zaległe · 1'), findsOneWidget);
    expect(find.text('Dziś · 1'), findsOneWidget);
    expect(find.text('Nadchodzące · 1'), findsOneWidget);
    expect(find.text('Zrobione · 1'), findsOneWidget);
    // Done is collapsed until opened.
    expect(find.text('Finished'), findsNothing);
    await tester.tap(find.text('Zrobione · 1'));
    await tester.pumpAndSettle();
    expect(find.text('Finished'), findsOneWidget);
  });

  testWidgets('the app follows the system dark mode', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(_providers(const MyApp()));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(MainScreen));
    expect(Theme.of(context).brightness, Brightness.dark);
  });
}

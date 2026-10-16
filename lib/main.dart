import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'providers/diary_provider.dart';
import 'providers/task_provider.dart';
import 'providers/settings_provider.dart';
import 'services/ai_service.dart';
import 'services/notification_service.dart';
import 'services/photo_storage.dart';
import 'screens/main_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PhotoStorage.instance.init();
  await initializeDateFormatting();

  // Read before the first frame so the app starts in the right language and
  // colours, and notifications are written in that language.
  final settings = SettingsProvider();
  await settings.loaded;
  final notifications = NotificationService.instance;
  notifications.strings = settings.strings;
  settings.addListener(() => notifications.strings = settings.strings);
  try {
    await notifications.init();
  } catch (e) {
    debugPrint('Notifications are unavailable: $e');
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        Provider<AIService>(create: (_) => AIService()),
        ChangeNotifierProvider(create: (_) => DiaryProvider()..loadNotes()),
        ChangeNotifierProvider(create: (_) => TaskProvider()..loadTasks()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  static ThemeData _theme(Color seed, Brightness brightness) => ThemeData(
        colorScheme:
            ColorScheme.fromSeed(seedColor: seed, brightness: brightness),
        useMaterial3: true,
      );

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    return MaterialApp(
      title: 'Memory Diary & Planner',
      theme: _theme(settings.primaryColor, Brightness.light),
      darkTheme: _theme(settings.primaryColor, Brightness.dark),
      themeMode: ThemeMode.system,
      // Date pickers and other built-in widgets follow the app's language.
      locale: Locale(settings.strings.localeCode),
      supportedLocales: const [Locale('pl'), Locale('en'), Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const MainScreen(),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/diary_provider.dart';
import 'providers/task_provider.dart';
import 'providers/settings_provider.dart';
import 'services/ai_service.dart';
import 'screens/main_screen.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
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

  @override
  Widget build(BuildContext context) {
    final primaryColor = context.watch<SettingsProvider>().primaryColor;
    return MaterialApp(
      title: 'Memory Diary & Planner',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: primaryColor),
        useMaterial3: true,
      ),
      home: const MainScreen(),
    );
  }
}

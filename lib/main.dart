import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/diary_provider.dart';
import 'providers/task_provider.dart';
import 'services/ai_service.dart';
import 'screens/main_screen.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        // #8 — single shared AIService instance; avoids repeated secure-storage reads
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
    return MaterialApp(
      title: 'Memory Diary & Planner',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const MainScreen(),
    );
  }
}

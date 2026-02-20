import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/diary_provider.dart';
import '../models/note.dart';
import 'add_edit_note_screen.dart';

class MemoriesScreen extends StatelessWidget {
  const MemoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight + 60),
        child: Container(
          padding: const EdgeInsets.only(top: 24, left: 16, right: 16, bottom: 16),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF9C27B0), Color(0xFFE91E63)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Text(
                  'Memory Diary & Planner',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Przechowuj wspomnienia, planuj przyszłość',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Consumer<DiaryProvider>(
        builder: (context, provider, child) {
          // #6 — filtering logic lives in the provider
          final sameDayNotes = provider.memoriesThisDay;
          final sameMonthNotes = provider.memoriesThisMonth;
          
          if (sameDayNotes.isEmpty && sameMonthNotes.isEmpty) {
             return const Center(child: Text('Brak wspomnień z tego okresu w przeszłości.'));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (sameDayNotes.isNotEmpty) ...[
                const MemorySectionHeader(icon: Icons.access_time, title: 'W tym dniu w przeszłości'),
                ...sameDayNotes.map((note) => MemoryCard(note: note, color: Colors.blue)),
                const SizedBox(height: 16),
              ],
              if (sameMonthNotes.isNotEmpty) ...[
                const MemorySectionHeader(icon: Icons.history, title: 'W tym miesiącu w przeszłości'),
                 ...sameMonthNotes.map((note) => MemoryCard(note: note, color: Colors.orange)),
              ],
            ],
          );
        },
      ),
    );
  }
}

class MemorySectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;

  const MemorySectionHeader({super.key, required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.deepPurple),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}

class MemoryCard extends StatelessWidget {
  final Note note;
  final Color color;

  const MemoryCard({
    super.key,
    required this.note,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cover = note.coverImagePath;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border(
          left: BorderSide(color: color, width: 4),
        ),
      ),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AddEditNoteScreen(note: note),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          if (cover != null)
            Image.file(
              File(cover),
              height: 120,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, _) => const SizedBox.shrink(),
            ),
          ListTile(
            title: Text(
              note.title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(DateFormat('yyyy-MM-dd').format(note.date)),
            trailing: note.images.length > 1
                ? Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${note.images.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                : null,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          ),
        ],
        ),
      ),
    );
  }
}

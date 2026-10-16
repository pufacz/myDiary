import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/note.dart';
import '../models/note_image.dart';
import '../providers/diary_provider.dart';
import '../providers/settings_provider.dart';
import 'add_edit_note_screen.dart';
import 'photo_viewer_screen.dart';
import 'shared_widgets.dart';

/// Reading an entry. Editing is one tap away but never happens by accident.
class NoteViewScreen extends StatelessWidget {
  final Note note;

  const NoteViewScreen({super.key, required this.note});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>().strings;
    // Show the latest saved version, e.g. after coming back from the editor.
    var current = note;
    for (final n in context.watch<DiaryProvider>().notes) {
      if (n.uuid == note.uuid) current = n;
    }
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const GradientAppBarBackground(),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: s.editNoteTitle,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => AddEditNoteScreen(note: current)),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: s.delete,
            onPressed: () {
              deleteNoteWithUndo(context, current);
              Navigator.pop(context);
            },
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.only(bottom: 24 + MediaQuery.of(context).padding.bottom),
        children: [
          if (current.images.isNotEmpty) _PhotoPager(images: current.images),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.formatLongDate(current.date),
                  style: textTheme.labelLarge?.copyWith(color: colors.primary),
                ),
                const SizedBox(height: 8),
                SelectableText(
                  current.title,
                  style: textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                SelectableText(
                  current.content,
                  style: textTheme.bodyLarge?.copyWith(height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoPager extends StatefulWidget {
  final List<NoteImage> images;
  const _PhotoPager({required this.images});

  @override
  State<_PhotoPager> createState() => _PhotoPagerState();
}

class _PhotoPagerState extends State<_PhotoPager> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        SizedBox(
          height: 280,
          child: PageView.builder(
            itemCount: images.length,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, index) => GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      PhotoViewerScreen(images: images, initialIndex: index),
                ),
              ),
              child: NotePhoto(images[index].imagePath,
                  height: 280, width: double.infinity),
            ),
          ),
        ),
        if (images.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 0; i < images.length; i++)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i == _page ? colors.primary : colors.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

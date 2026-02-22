import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:native_exif/native_exif.dart';
import '../models/note.dart';
import '../models/note_image.dart';
import '../providers/diary_provider.dart';
import '../providers/settings_provider.dart';
import '../services/ai_service.dart';

class AddEditNoteScreen extends StatefulWidget {
  final Note? note;

  const AddEditNoteScreen({super.key, this.note});

  @override
  State<AddEditNoteScreen> createState() => _AddEditNoteScreenState();
}

class _AddEditNoteScreenState extends State<AddEditNoteScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  DateTime _selectedDate = DateTime.now();
  List<NoteImage> _images = [];
  final ImagePicker _picker = ImagePicker();
  late final AIService _aiService;
  bool _isGenerating = false;
  bool _isExpandGenerating = false;

  @override
  void initState() {
    super.initState();
    _aiService = context.read<AIService>();
    _titleController =
        TextEditingController(text: widget.note?.title ?? '');
    _contentController =
        TextEditingController(text: widget.note?.content ?? '');
    if (widget.note != null) {
      _selectedDate = widget.note!.date;
      if (widget.note!.images.isNotEmpty) {
        _images = List.from(widget.note!.images);
      } else if (widget.note!.imagePath != null) {
        _images = [
          NoteImage(
            noteId: widget.note!.id ?? 0,
            imagePath: widget.note!.imagePath!,
            isDefault: true,
            sortOrder: 0,
          ),
        ];
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final List<XFile> picked = await _picker.pickMultiImage();
    if (picked.isEmpty) return;

    DateTime? imageDate;
    try {
      final exif = await Exif.fromPath(picked.first.path);
      final originalDate = await exif.getOriginalDate();
      await exif.close();
      if (originalDate != null) imageDate = originalDate;
    } catch (e) {
      debugPrint('Error reading EXIF data: $e');
    }

    setState(() {
      final wasEmpty = _images.isEmpty;
      final startIndex = _images.length;
      for (int i = 0; i < picked.length; i++) {
        _images.add(NoteImage(
          noteId: widget.note?.id ?? 0,
          imagePath: picked[i].path,
          isDefault: wasEmpty && i == 0,
          sortOrder: startIndex + i,
        ));
      }
      if (imageDate != null) _selectedDate = imageDate;
    });
  }

  void _removeImage(int index) {
    setState(() {
      final wasDefault = _images[index].isDefault;
      _images.removeAt(index);
      if (wasDefault && _images.isNotEmpty) _images[0].isDefault = true;
    });
  }

  void _setDefault(int index) {
    setState(() {
      for (int i = 0; i < _images.length; i++) {
        _images[i].isDefault = (i == index);
      }
    });
  }

  Future<void> _generateTitle() async {
    final settings = context.read<SettingsProvider>();
    final s = settings.strings;
    if (_contentController.text.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.aiEmptyTitle)));
      return;
    }
    setState(() => _isGenerating = true);
    try {
      final title = await _aiService.generateTitle(
        _contentController.text,
        langInstruction: s.aiLanguageInstruction,
      );
      if (title.isNotEmpty) {
        setState(() => _titleController.text = title);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  '${context.read<SettingsProvider>().strings.aiError}: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  Future<void> _expandNote() async {
    final settings = context.read<SettingsProvider>();
    final s = settings.strings;
    if (_contentController.text.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.aiEmptyExpand)));
      return;
    }
    setState(() => _isExpandGenerating = true);
    try {
      final original = _contentController.text;
      final versions = await _aiService.expandNoteMultiple(
        original,
        stylePrompt: settings.currentStylePrompt,
        langInstruction: s.aiLanguageInstruction,
      );
      if (!mounted) return;

      final sNow = context.read<SettingsProvider>().strings;
      final chosen = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (context) => _AiExpandSheet(
          original: original,
          versions: versions,
          strings: sNow,
        ),
      );

      if (chosen != null && mounted) {
        setState(() => _contentController.text = chosen);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  '${context.read<SettingsProvider>().strings.aiError}: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExpandGenerating = false);
    }
  }

  Future<void> _saveNote() async {
    if (_formKey.currentState!.validate()) {
      final coverPath = _images.isNotEmpty
          ? _images
              .firstWhere((img) => img.isDefault,
                  orElse: () => _images.first)
              .imagePath
          : null;

      final note = Note(
        id: widget.note?.id,
        title: _titleController.text,
        content: _contentController.text,
        date: _selectedDate,
        imagePath: coverPath,
        images: _images,
      );

      final provider = Provider.of<DiaryProvider>(context, listen: false);
      if (widget.note == null) {
        await provider.addNote(note);
      } else {
        await provider.updateNote(note);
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

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final s = settings.strings;
    final gradient = settings.gradientColors;
    final bool anyBusy = _isGenerating || _isExpandGenerating;

    return Scaffold(
      appBar: AppBar(
        title: Text(
            widget.note == null ? s.newNoteTitle : s.editNoteTitle),
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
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
                maxLength: 100,
                decoration: InputDecoration(
                  labelText: s.fieldTitle,
                  border: const OutlineInputBorder(),
                  counterText: '',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return s.formErrorTitle;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    '${s.noteDateLabel}: ${DateFormat('yyyy-MM-dd').format(_selectedDate)}',
                    style: const TextStyle(fontSize: 16),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _selectDate(context),
                    icon: const Icon(Icons.calendar_today),
                    label: Text(s.changeDate),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (anyBusy)
                LinearProgressIndicator(
                  backgroundColor:
                      gradient[0].withValues(alpha: 0.2),
                  color: gradient[0],
                ),
              if (anyBusy) const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: anyBusy ? null : _generateTitle,
                    icon: const Icon(Icons.auto_awesome, size: 18),
                    label: Text(s.generateTitleBtn),
                    style: TextButton.styleFrom(
                      foregroundColor: gradient[1],
                    ),
                  ),
                ],
              ),
              TextFormField(
                controller: _contentController,
                maxLength: 10000,
                decoration: InputDecoration(
                  labelText: s.fieldContent,
                  border: const OutlineInputBorder(),
                  alignLabelWithHint: true,
                  counterText: '',
                ),
                maxLines: 5,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return s.formErrorContent;
                  }
                  return null;
                },
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: anyBusy ? null : _expandNote,
                    icon: const Icon(Icons.auto_fix_high, size: 18),
                    label: Text(s.expandAIBtn),
                    style: TextButton.styleFrom(
                      foregroundColor: gradient[0],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_images.isNotEmpty) ...[
                SizedBox(
                  height: 120,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _images.length,
                    itemBuilder: (context, index) {
                      final img = _images[index];
                      return Container(
                        margin: const EdgeInsets.only(right: 8),
                        width: 100,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: img.isDefault
                              ? Border.all(
                                  color: gradient[0], width: 2)
                              : Border.all(
                                  color: Colors.grey.shade300,
                                  width: 1),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(7),
                              child: Image.file(
                                File(img.imagePath),
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, _) =>
                                    const Center(
                                  child: Icon(Icons.broken_image,
                                      color: Colors.grey),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 0,
                              right: 0,
                              child: GestureDetector(
                                onTap: () => _removeImage(index),
                                child: Container(
                                  decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.only(
                                      topRight: Radius.circular(7),
                                      bottomLeft: Radius.circular(6),
                                    ),
                                  ),
                                  padding: const EdgeInsets.all(3),
                                  child: const Icon(Icons.close,
                                      color: Colors.white, size: 14),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: GestureDetector(
                                onTap: () => _setDefault(index),
                                child: Container(
                                  decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.only(
                                      bottomRight: Radius.circular(7),
                                      topLeft: Radius.circular(6),
                                    ),
                                  ),
                                  padding: const EdgeInsets.all(3),
                                  child: Icon(
                                    img.isDefault
                                        ? Icons.star
                                        : Icons.star_border,
                                    color: Colors.amber,
                                    size: 14,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
              ],
              TextButton.icon(
                onPressed: _pickImage,
                icon: const Icon(Icons.image),
                label: Text(_images.isEmpty
                    ? s.addPhoto
                    : s.addMorePhotos),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _saveNote,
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

// ---------------------------------------------------------------------------
// AI Expand bottom-sheet picker
// ---------------------------------------------------------------------------

class _AiExpandSheet extends StatefulWidget {
  final String original;
  final List<String> versions;
  final AppStrings strings;

  const _AiExpandSheet({
    required this.original,
    required this.versions,
    required this.strings,
  });

  @override
  State<_AiExpandSheet> createState() => _AiExpandSheetState();
}

class _AiExpandSheetState extends State<_AiExpandSheet> {
  int? _selectedIndex;

  List<String> get _allOptions => [widget.original, ...widget.versions];

  List<String> get _allLabels {
    final s = widget.strings;
    final labels = [s.original];
    for (int i = 0; i < widget.versions.length; i++) {
      labels.add('${s.versionPrefix} ${i + 1}');
    }
    return labels;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final gradient =
        context.read<SettingsProvider>().gradientColors;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  s.chooseVersion,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _allOptions.length,
                itemBuilder: (context, index) {
                  final isSelected = _selectedIndex == index;
                  return GestureDetector(
                    onTap: () =>
                        setState(() => _selectedIndex = index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? gradient[0]
                              : Colors.grey.shade300,
                          width: isSelected ? 2 : 1,
                        ),
                        color: isSelected
                            ? gradient[0].withValues(alpha: 0.08)
                            : Colors.transparent,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _allLabels[index],
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isSelected
                                  ? gradient[0]
                                  : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _allOptions[index],
                            maxLines: 6,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Colors.grey[700]),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  MediaQuery.of(context).viewInsets.bottom +
                      MediaQuery.of(context).viewPadding.bottom +
                      16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.black87,
                        side: BorderSide(color: Colors.grey.shade400),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(s.cancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _selectedIndex == null
                          ? null
                          : () => Navigator.pop(
                              context, _allOptions[_selectedIndex!]),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: gradient[0],
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(s.apply),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

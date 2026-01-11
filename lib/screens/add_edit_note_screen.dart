import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:native_exif/native_exif.dart';
import '../models/note.dart';
import '../providers/diary_provider.dart';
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
  String? _imagePath;
  final ImagePicker _picker = ImagePicker();
  final AIService _aiService = AIService();
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note?.title ?? '');
    _contentController = TextEditingController(text: widget.note?.content ?? '');
    if (widget.note != null) {
      _selectedDate = widget.note!.date;
      _imagePath = widget.note!.imagePath;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      DateTime? imageDate;
      try {
        final exif = await Exif.fromPath(image.path);
        final originalDate = await exif.getOriginalDate();
        await exif.close();
        if (originalDate != null) {
          imageDate = originalDate;
        }
      } catch (e) {
        // Prepare to ignore if exif data is missing or corrupted
        debugPrint('Error reading EXIF data: $e');
      }

      setState(() {
        _imagePath = image.path;
        if (imageDate != null) {
          _selectedDate = imageDate;
        }
      });
    }
  }

  Future<void> _generateTitle() async {
    if (_contentController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wpisz treść notatki, aby wygenerować tytuł.')),
      );
      return;
    }
    setState(() => _isGenerating = true);
    try {
      final title = await _aiService.generateTitle(_contentController.text);
      if (title.isNotEmpty) {
        setState(() {
          _titleController.text = title;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Błąd AI: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  Future<void> _expandNote() async {
    if (_contentController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wpisz treść notatki, aby ją rozwinąć.')),
      );
      return;
    }
    setState(() => _isGenerating = true);
    try {
      final expanded = await _aiService.expandNote(_contentController.text);
      if (expanded.isNotEmpty) {
        setState(() {
          _contentController.text = expanded;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Błąd AI: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  Future<void> _saveNote() async {
    if (_formKey.currentState!.validate()) {
      final note = Note(
        id: widget.note?.id,
        title: _titleController.text,
        content: _contentController.text,
        date: _selectedDate,
        imagePath: _imagePath,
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
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.note == null ? 'Nowy Wpis' : 'Edytuj Wpis'),
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF9C27B0), Color(0xFFE91E63)],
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
                decoration: const InputDecoration(
                  labelText: 'Tytuł',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Proszę podać tytuł';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    'Data: ${DateFormat('yyyy-MM-dd').format(_selectedDate)}',
                    style: const TextStyle(fontSize: 16),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _selectDate(context),
                    icon: const Icon(Icons.calendar_today),
                    label: const Text('Zmień datę'),
                  ),
                ],
              ),

              const SizedBox(height: 16),
              if (_isGenerating)
                const LinearProgressIndicator(
                   backgroundColor: Color(0xFFE1BEE7),
                   color: Color(0xFFAB47BC),
                ),
              if (_isGenerating) const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: _isGenerating ? null : _generateTitle,
                    icon: const Icon(Icons.auto_awesome, size: 18),
                    label: const Text('Generuj Tytuł'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFE91E63),
                    ),
                  ),
                ],
              ),
              TextFormField(
                controller: _contentController,
                decoration: const InputDecoration(
                  labelText: 'Treść',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                maxLines: 5,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Proszę wpisać treść';
                  }
                  return null;
                },
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: _isGenerating ? null : _expandNote,
                    icon: const Icon(Icons.auto_fix_high, size: 18),
                    label: const Text('Rozwiń (AI)'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF9C27B0),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_imagePath != null)
                Stack(
                  alignment: Alignment.topRight,
                  children: [
                    Image.file(
                      File(_imagePath!),
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white, shadows: [Shadow(blurRadius: 2, color: Colors.black)]),
                      onPressed: () {
                        setState(() {
                          _imagePath = null;
                        });
                      },
                    ),
                  ],
                ),
              TextButton.icon(
                onPressed: _pickImage,
                icon: const Icon(Icons.image),
                label: Text(_imagePath == null ? 'Dodaj zdjęcie' : 'Zmień zdjęcie'),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _saveNote,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFAB47BC), // Lighter purple
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Zapisz'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

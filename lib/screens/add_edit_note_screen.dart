import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:native_exif/native_exif.dart';
import '../models/note.dart';
import '../models/note_image.dart';
import '../providers/diary_provider.dart';
import '../providers/settings_provider.dart';
import '../services/ai_service.dart';
import 'shared_widgets.dart';

class AddEditNoteScreen extends StatefulWidget {
  final Note? note;

  const AddEditNoteScreen({super.key, this.note});

  @override
  State<AddEditNoteScreen> createState() => _AddEditNoteScreenState();
}

class _AddEditNoteScreenState extends State<AddEditNoteScreen> {
  static const _maxContentLength = 10000;

  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  DateTime _selectedDate = DateTime.now();
  List<NoteImage> _images = [];
  final ImagePicker _picker = ImagePicker();
  late final AIService _aiService;
  bool _isGenerating = false;
  bool _isExpandGenerating = false;
  bool _isSaving = false;
  // True once the date was set on purpose (by hand, or from a photo).
  bool _dateTouched = false;
  // What the form held when it opened, to tell whether leaving loses work.
  late final String _initialState;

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
      // Copies, so that leaving without saving leaves the note untouched.
      _images = widget.note!.images.map((img) => img.copy()).toList();
    }
    _initialState = _formState();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  String _formState() => [
        _titleController.text,
        _contentController.text,
        _selectedDate.toIso8601String(),
        for (final img in _images) '${img.imagePath}|${img.isDefault}',
      ].join('\u0000');

  bool get _isDirty => _formState() != _initialState;

  Future<void> _onBack() async {
    if (!_isDirty) {
      Navigator.pop(context);
      return;
    }
    final s = context.read<SettingsProvider>().strings;
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.discardChangesTitle),
        content: Text(s.discardChangesMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.keepEditing),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.discard),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.pop(context);
  }

  Future<void> _addPhotos() async {
    final s = context.read<SettingsProvider>().strings;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(s.fromGallery),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(s.takePhoto),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final List<XFile> picked;
    if (source == ImageSource.camera) {
      final photo = await _picker.pickImage(source: ImageSource.camera);
      picked = [if (photo != null) photo];
    } else {
      picked = await _picker.pickMultiImage();
    }
    if (picked.isEmpty || !mounted) return;
    await _addPicked(picked);
  }

  Future<void> _addPicked(List<XFile> picked) async {
    DateTime? imageDate;
    try {
      final exif = await Exif.fromPath(picked.first.path);
      final originalDate = await exif.getOriginalDate();
      await exif.close();
      if (originalDate != null) imageDate = originalDate;
    } catch (e) {
      debugPrint('Error reading EXIF data: $e');
    }
    if (!mounted) return;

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
    });

    final photoDate = imageDate;
    if (photoDate == null || DateUtils.isSameDay(photoDate, _selectedDate)) {
      return;
    }
    if (widget.note == null && !_dateTouched) {
      setState(() {
        _selectedDate = photoDate;
        _dateTouched = true;
      });
      return;
    }
    // The date was chosen deliberately: offer the photo's date, don't force it.
    final s = context.read<SettingsProvider>().strings;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('${s.usePhotoDate} ${s.formatShortDate(photoDate)}?'),
      duration: const Duration(seconds: 8),
      persist: false,
      action: SnackBarAction(
        label: s.yes,
        onPressed: () {
          if (mounted) setState(() => _selectedDate = photoDate);
        },
      ),
    ));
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

  void _reorderImage(int oldIndex, int newIndex) {
    setState(() {
      // newIndex counts the dragged item still in its old place.
      if (newIndex > oldIndex) newIndex -= 1;
      _images.insert(newIndex, _images.removeAt(oldIndex));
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
    if (_isSaving) return;
    if (_formKey.currentState!.validate()) {
      setState(() => _isSaving = true);
      final note = Note(
        id: widget.note?.id,
        uuid: widget.note?.uuid,
        title: _titleController.text,
        content: _contentController.text,
        date: _selectedDate,
        images: _images,
      );

      final provider = Provider.of<DiaryProvider>(context, listen: false);
      try {
        if (widget.note == null) {
          await provider.addNote(note);
        } else {
          await provider.updateNote(note);
        }
      } finally {
        if (mounted) setState(() => _isSaving = false);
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
        _dateTouched = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final s = settings.strings;
    final gradient = settings.gradientColors;
    final colors = Theme.of(context).colorScheme;
    final bool anyBusy = _isGenerating || _isExpandGenerating;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.note == null ? s.newNoteTitle : s.editNoteTitle),
          flexibleSpace: const GradientAppBarBackground(),
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.check),
              tooltip: s.save,
              onPressed: _isSaving ? null : _saveNote,
            ),
          ],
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
                  textCapitalization: TextCapitalization.sentences,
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
                    Expanded(
                      child: Text(
                        s.formatLongDate(_selectedDate),
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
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
                    backgroundColor: gradient[0].withValues(alpha: 0.2),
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
                  maxLength: _maxContentLength,
                  minLines: 8,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  // The counter only appears when the limit is close.
                  buildCounter: (context,
                          {required currentLength,
                          required isFocused,
                          required maxLength}) =>
                      maxLength != null && currentLength > maxLength - 500
                          ? Text('$currentLength / $maxLength')
                          : null,
                  decoration: InputDecoration(
                    labelText: s.fieldContent,
                    border: const OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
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
                    child: ReorderableListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _images.length,
                      onReorder: _reorderImage,
                      itemBuilder: (context, index) => _Thumbnail(
                        key: ObjectKey(_images[index]),
                        image: _images[index],
                        highlight: gradient[0],
                        onRemove: () => _removeImage(index),
                        onSetDefault: () => _setDefault(index),
                      ),
                    ),
                  ),
                  if (_images.length > 1)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        s.photoReorderHint,
                        style: TextStyle(
                            fontSize: 12, color: colors.onSurfaceVariant),
                      ),
                    ),
                  const SizedBox(height: 8),
                ],
                TextButton.icon(
                  onPressed: _addPhotos,
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: Text(_images.isEmpty ? s.addPhoto : s.addMorePhotos),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _isSaving ? null : _saveNote,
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
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  final NoteImage image;
  final Color highlight;
  final VoidCallback onRemove;
  final VoidCallback onSetDefault;

  const _Thumbnail({
    super.key,
    required this.image,
    required this.highlight,
    required this.onRemove,
    required this.onSetDefault,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      width: 100,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: image.isDefault
            ? Border.all(color: highlight, width: 2)
            : Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
                width: 1),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: NotePhoto(image.imagePath, width: 100, height: 120),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(7),
                    bottomLeft: Radius.circular(6),
                  ),
                ),
                padding: const EdgeInsets.all(3),
                child: const Icon(Icons.close, color: Colors.white, size: 14),
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: GestureDetector(
              onTap: onSetDefault,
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
                  image.isDefault ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                  size: 14,
                ),
              ),
            ),
          ),
        ],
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
    final colors = Theme.of(context).colorScheme;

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
                color: colors.outlineVariant,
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
                              : colors.outlineVariant,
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
                                  : colors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _allOptions[index],
                            maxLines: 6,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: colors.onSurfaceVariant),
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

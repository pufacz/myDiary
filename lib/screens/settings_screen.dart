import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../services/ai_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _apiKeyController = TextEditingController();
  bool _isLoading = true;
  bool _isValidating = false;

  late final AIService _aiService;

  @override
  void initState() {
    super.initState();
    _aiService = context.read<AIService>();
    _loadApiKey();
  }

  Future<void> _loadApiKey() async {
    final apiKey = await _aiService.getApiKey();
    if (apiKey != null) _apiKeyController.text = apiKey;
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _saveApiKey() async {
    final s = context.read<SettingsProvider>().strings;
    final key = _apiKeyController.text.trim();
    if (key.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.enterAPIKeyMsg)));
      return;
    }

    setState(() => _isValidating = true);

    try {
      final isValid = await _aiService.validateApiKey(key);
      if (!mounted) return;

      if (isValid) {
        await _aiService.saveApiKey(key);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(
                    context.read<SettingsProvider>().strings.apiKeySavedMsg)),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                context.read<SettingsProvider>().strings.apiKeyInvalidMsg),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                context.read<SettingsProvider>().strings.networkErrorMsg),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isValidating = false);
    }
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final s = settings.strings;
    final gradient = settings.gradientColors;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.settingsTitle),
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
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.fromLTRB(
                  16, 16, 16, 16 + MediaQuery.of(context).padding.bottom),
              children: [
                // ── Language ─────────────────────────────────────
                _SectionHeader(title: s.settingsLanguageSection),
                const SizedBox(height: 8),
                _LanguagePicker(settings: settings),
                const SizedBox(height: 24),

                // ── Writing style ────────────────────────────────
                _SectionHeader(title: s.settingsWritingStyleSection),
                const SizedBox(height: 8),
                _WritingStylePicker(settings: settings),
                const SizedBox(height: 24),

                // ── Color theme ──────────────────────────────────
                _SectionHeader(title: s.settingsColorsSection),
                const SizedBox(height: 8),
                _ColorThemePicker(settings: settings),
                const SizedBox(height: 24),

                // ── AI Configuration ─────────────────────────────
                _SectionHeader(title: s.settingsAISection),
                const SizedBox(height: 8),
                Text(
                  s.settingsAPIKeyHint,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _apiKeyController,
                  decoration: InputDecoration(
                    labelText: 'Google Gemini API Key',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.key),
                  ),
                  obscureText: true,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isValidating ? null : _saveApiKey,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: gradient[0],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: _isValidating
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(s.saveAPIKeyBtn),
                  ),
                ),
              ],
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// Language picker
// ---------------------------------------------------------------------------

class _LanguagePicker extends StatelessWidget {
  final SettingsProvider settings;
  const _LanguagePicker({required this.settings});

  @override
  Widget build(BuildContext context) {
    final languages = [
      (AppLanguage.polish, '🇵🇱', 'Polski'),
      (AppLanguage.english, '🇬🇧', 'English'),
      (AppLanguage.spanish, '🇪🇸', 'Español'),
    ];

    return Row(
      children: languages.map((entry) {
        final (lang, flag, name) = entry;
        final isSelected = settings.language == lang;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: _SelectableChip(
              label: '$flag $name',
              selected: isSelected,
              color: settings.primaryColor,
              onTap: () => settings.setLanguage(lang),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ---------------------------------------------------------------------------
// Writing style picker
// ---------------------------------------------------------------------------

class _WritingStylePicker extends StatelessWidget {
  final SettingsProvider settings;
  const _WritingStylePicker({required this.settings});

  @override
  Widget build(BuildContext context) {
    final s = settings.strings;
    final colors = Theme.of(context).colorScheme;

    return Column(
      children: List.generate(
        SettingsProvider.stylePrompts.length,
        (i) {
          final isSelected = settings.styleIndex == i;
          final primaryColor = settings.primaryColor;

          return GestureDetector(
            onTap: () => settings.setStyle(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isSelected
                    ? primaryColor.withValues(alpha: 0.08)
                    : colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? primaryColor
                      : colors.outlineVariant,
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected ? primaryColor : Colors.transparent,
                      border: Border.all(
                        color: isSelected
                            ? primaryColor
                            : colors.outline,
                        width: 2,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check,
                            size: 14, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.writingStyleNames[i],
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isSelected
                                ? primaryColor
                                : colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.writingStyleDescriptions[i],
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Color theme picker
// ---------------------------------------------------------------------------

class _ColorThemePicker extends StatelessWidget {
  final SettingsProvider settings;
  const _ColorThemePicker({required this.settings});

  @override
  Widget build(BuildContext context) {
    final names = settings.strings.colorThemeNames;

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: List.generate(
        SettingsProvider.colorThemes.length,
        (i) {
          final theme = SettingsProvider.colorThemes[i];
          final isSelected = settings.themeIndex == i;
          return GestureDetector(
            onTap: () => settings.setTheme(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: theme.colors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                border: isSelected
                    ? Border.all(color: Colors.white, width: 3)
                    : null,
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: theme.color1.withValues(alpha: 0.5),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        )
                      ]
                    : [],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isSelected) ...[
                    const Icon(Icons.check,
                        color: Colors.white, size: 16),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    names[i],
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

class _SelectableChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _SelectableChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? color : colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? color : colors.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight:
                  selected ? FontWeight.bold : FontWeight.normal,
              color: selected ? Colors.white : colors.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

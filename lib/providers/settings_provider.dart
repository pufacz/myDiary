import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_strings.dart';

export '../l10n/app_strings.dart' show AppLanguage, AppStrings;

class AppColorTheme {
  final Color color1;
  final Color color2;
  const AppColorTheme(this.color1, this.color2);
  List<Color> get colors => [color1, color2];
}

class SettingsProvider extends ChangeNotifier {
  static const _langKey = 'app_language';
  static const _themeKey = 'app_theme_index';
  static const _styleKey = 'app_writing_style';
  static const _lastBackupKey = 'last_backup_at';

  AppLanguage _language = AppLanguage.polish;
  int _themeIndex = 0;
  int _styleIndex = 0;
  DateTime? _lastBackupAt;

  AppLanguage get language => _language;
  int get themeIndex => _themeIndex;
  int get styleIndex => _styleIndex;

  /// When a backup was last handed to the save dialog or share sheet.
  DateTime? get lastBackupAt => _lastBackupAt;
  AppStrings get strings => AppStrings.of(_language);

  // ── Color themes ────────────────────────────────────────────────────────────

  static const List<AppColorTheme> colorThemes = [
    AppColorTheme(Color(0xFF9C27B0), Color(0xFFE91E63)), // Purple/Pink (default)
    AppColorTheme(Color(0xFF1565C0), Color(0xFF00ACC1)), // Blue/Cyan
    AppColorTheme(Color(0xFF2E7D32), Color(0xFF43A047)), // Green
    AppColorTheme(Color(0xFFE65100), Color(0xFFFF8F00)), // Orange
    AppColorTheme(Color(0xFFC62828), Color(0xFFF44336)), // Red
  ];

  List<Color> get gradientColors => colorThemes[_themeIndex].colors;
  Color get primaryColor => colorThemes[_themeIndex].color1;

  // ── Writing style prompts (English — used directly in AI prompts) ───────────

  /// Each prompt describes the style. Injected into expandNote calls.
  static const List<String> stylePrompts = [
    'vivid, storytelling style with rich sensory descriptions and emotional depth',
    'reflective, introspective style with personal insights and thoughtful depth',
    'poetic, lyrical style with beautiful language, metaphors and imagery',
    'concise, minimalist style — brief and impactful, every word earns its place',
    'journalistic, structured style with factual precision and clear narrative',
  ];

  /// Returns the AI style instruction for the currently selected style.
  String get currentStylePrompt => stylePrompts[_styleIndex];

  // ── Lifecycle ────────────────────────────────────────────────────────────────

  SettingsProvider() {
    loaded = _load();
  }

  /// Completes once the saved settings have been read.
  late final Future<void> loaded;

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final langIdx = (prefs.getInt(_langKey) ?? 0)
        .clamp(0, AppLanguage.values.length - 1);
    final themeIdx = (prefs.getInt(_themeKey) ?? 0)
        .clamp(0, colorThemes.length - 1);
    final styleIdx = (prefs.getInt(_styleKey) ?? 0)
        .clamp(0, stylePrompts.length - 1);
    _language = AppLanguage.values[langIdx];
    _themeIndex = themeIdx;
    _styleIndex = styleIdx;
    final lastBackup = prefs.getInt(_lastBackupKey);
    _lastBackupAt = lastBackup == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(lastBackup);
    notifyListeners();
  }

  Future<void> setLanguage(AppLanguage lang) async {
    if (_language == lang) return;
    _language = lang;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_langKey, lang.index);
  }

  Future<void> setTheme(int index) async {
    final clamped = index.clamp(0, colorThemes.length - 1);
    if (_themeIndex == clamped) return;
    _themeIndex = clamped;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_themeKey, clamped);
  }

  Future<void> setStyle(int index) async {
    final clamped = index.clamp(0, stylePrompts.length - 1);
    if (_styleIndex == clamped) return;
    _styleIndex = clamped;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_styleKey, clamped);
  }

  Future<void> markBackupDone() async {
    _lastBackupAt = DateTime.now();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastBackupKey, _lastBackupAt!.millisecondsSinceEpoch);
  }
}

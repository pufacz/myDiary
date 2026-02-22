import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

class AIService {
  final _storage = const FlutterSecureStorage();
  static const _apiKeyStorageKey = 'gemini_api_key';
  static const _modelName = 'gemini-flash-latest';

  // Injected into every expand prompt to forbid preamble text.
  static const _noPreambleRule =
      'IMPORTANT: Output ONLY the diary entry text itself. '
      'Do NOT write any introduction, preamble, header or meta-commentary '
      'such as "Here is...", "Here are...", "I have expanded...", '
      '"Here\'s the expanded version..." or anything similar. '
      'Start writing the diary entry immediately and end when it is complete.';

  Future<String?> getApiKey() async {
    return await _storage.read(key: _apiKeyStorageKey);
  }

  Future<void> saveApiKey(String apiKey) async {
    await _storage.write(key: _apiKeyStorageKey, value: apiKey);
  }

  Future<bool> validateApiKey(String key) async {
    if (key.isEmpty) return false;
    try {
      final model = GenerativeModel(model: _modelName, apiKey: key);
      await model.generateContent([Content.text('ping')]);
      return true;
    } on InvalidApiKey {
      return false;
    }
  }

  Future<GenerativeModel> _getModel() async {
    final apiKey = await getApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API Key not found. Please set it in Settings.');
    }
    return GenerativeModel(model: _modelName, apiKey: apiKey);
  }

  // ── Title generation ────────────────────────────────────────────────────────

  Future<String> generateTitle(String content,
      {String langInstruction = ''}) async {
    try {
      final model = await _getModel();
      final lang = langInstruction.isNotEmpty ? ' $langInstruction' : '';
      final prompt =
          'Generate a short, concise title (max 5–7 words) for the following '
          'diary entry. Output ONLY the title — no quotes, no punctuation at the '
          'end, no extra text.$lang\n\nEntry: "$content"';
      final response = await model.generateContent([Content.text(prompt)]);
      return response.text?.trim() ?? '';
    } catch (e) {
      throw Exception('Failed to generate title: $e');
    }
  }

  // ── Single expansion (legacy, kept for compatibility) ───────────────────────

  Future<String> expandNote(String content,
      {String stylePrompt = '', String langInstruction = ''}) async {
    try {
      final model = await _getModel();
      final style = stylePrompt.isNotEmpty
          ? stylePrompt
          : 'vivid, storytelling style';
      final lang = langInstruction.isNotEmpty ? ' $langInstruction' : '';
      final prompt = _buildExpandPrompt(
          content: content, style: style, focus: '', lang: lang);
      final response = await model.generateContent([Content.text(prompt)]);
      return response.text?.trim() ?? content;
    } catch (e) {
      throw Exception('Failed to expand note: $e');
    }
  }

  // ── Multiple expansions (shown in the version picker sheet) ─────────────────

  /// Generates [count] versions of the entry, all in [stylePrompt] but with
  /// different sub-focuses so the user has a real choice.
  Future<List<String>> expandNoteMultiple(
    String content, {
    int count = 2,
    String stylePrompt = '',
    String langInstruction = '',
  }) async {
    final model = await _getModel();
    final style = stylePrompt.isNotEmpty
        ? stylePrompt
        : 'vivid, storytelling style';
    final lang = langInstruction.isNotEmpty ? ' $langInstruction' : '';

    // Two sub-focuses that work with any style — give the user real variety.
    final focuses = [
      'Emphasise sensory details, atmosphere and the flow of events.',
      'Emphasise emotions, inner thoughts and the personal meaning of the moment.',
    ];

    final futures = focuses.take(count).map((focus) async {
      try {
        final prompt = _buildExpandPrompt(
            content: content, style: style, focus: focus, lang: lang);
        final response =
            await model.generateContent([Content.text(prompt)]);
        return response.text?.trim() ?? content;
      } catch (_) {
        return content;
      }
    });

    return await Future.wait(futures);
  }

  // ── Prompt builder ───────────────────────────────────────────────────────────

  String _buildExpandPrompt({
    required String content,
    required String style,
    required String focus,
    required String lang,
  }) {
    final focusPart = focus.isNotEmpty ? '\n$focus' : '';
    return 'You are a diary writing assistant.\n'
        'Expand and enrich the following diary entry using a $style.\n'
        '$focusPart\n'
        '$_noPreambleRule\n'
        'Keep the original language of the entry.$lang\n\n'
        'Diary entry:\n"$content"';
  }
}

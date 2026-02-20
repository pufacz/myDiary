import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

class AIService {
  final _storage = const FlutterSecureStorage();
  static const _apiKeyStorageKey = 'gemini_api_key';
  
  // Use the flash model as requested for speed and efficiency
  static const _modelName = 'gemini-flash-latest';

  Future<String?> getApiKey() async {
    return await _storage.read(key: _apiKeyStorageKey);
  }

  Future<void> saveApiKey(String apiKey) async {
    await _storage.write(key: _apiKeyStorageKey, value: apiKey);
  }

  /// Returns true if [key] is accepted by the Gemini API.
  /// Returns false if [key] is empty or the server rejects it.
  /// Rethrows non-auth errors (e.g. no network) so the caller can
  /// distinguish "bad key" from "network unavailable".
  Future<bool> validateApiKey(String key) async {
    if (key.isEmpty) return false;
    try {
      final model = GenerativeModel(model: _modelName, apiKey: key);
      await model.generateContent([Content.text('ping')]);
      return true;
    } on InvalidApiKey {
      return false;
    }
    // All other exceptions (SocketException, etc.) propagate to the caller.
  }

  Future<GenerativeModel> _getModel() async {
    final apiKey = await getApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API Key not found. Please set it in Settings.');
    }
    return GenerativeModel(model: _modelName, apiKey: apiKey);
  }

  Future<String> generateTitle(String content) async {
    try {
      final model = await _getModel();
      final prompt = 'Generate a short, concise title (max 5-7 words) for the following diary entry. The title should capture the essence of the entry. Entry: "$content"';
      final response = await model.generateContent([Content.text(prompt)]);
      return response.text?.trim() ?? '';
    } catch (e) {
      throw Exception('Failed to generate title: $e');
    }
  }

  Future<String> expandNote(String content) async {
    try {
      final model = await _getModel();
      final prompt = 'Expand and improve the following diary entry. Make it more descriptive and engaging, while keeping the original meaning and tone. Keep it in the same language as the original text. Entry: "$content"';
      final response = await model.generateContent([Content.text(prompt)]);
      return response.text?.trim() ?? content;
    } catch (e) {
      throw Exception('Failed to expand note: $e');
    }
  }

  /// Generates [count] alternative expansions of the diary entry in parallel.
  /// Individual call failures fall back to [content] so the list always has
  /// [count] items.
  Future<List<String>> expandNoteMultiple(String content, {int count = 2}) async {
    final model = await _getModel();

    final prompts = [
      'Expand and improve the following diary entry in a vivid, storytelling style. Be descriptive and emotionally engaging, while keeping the original meaning and language. Entry: "$content"',
      'Expand and improve the following diary entry in a reflective, introspective style. Add depth and personal insight, while keeping the original meaning and language. Entry: "$content"',
    ];

    final futures = prompts.take(count).map((prompt) async {
      try {
        final response = await model.generateContent([Content.text(prompt)]);
        return response.text?.trim() ?? content;
      } catch (_) {
        return content;
      }
    });

    return await Future.wait(futures);
  }
}

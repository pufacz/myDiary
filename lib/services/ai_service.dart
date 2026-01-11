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
}

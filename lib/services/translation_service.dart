
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:get/get.dart';
import 'storage_service.dart';

class TranslationService extends GetxService {
  static const String _apiKey = '07ecea5864525ba8df9d8f8b1338070f';
  static const String _apiUrl = 'https://api.niutrans.com/NiuTransServer/translation';
  
  final StorageService _storage = Get.find<StorageService>();

  // For compatibility with UI binding, always true since it's an online API
  final isModelReady = true.obs;

  Future<String> translate(String text) async {
    if (text.isEmpty) return text;
    
    // Check cache first
    final cached = await _storage.getTranslation(text);
    if (cached != null) return cached;

    try {
      final response = await http.post(
        Uri.parse(_apiUrl),
        body: {
          'from': 'en',
          'to': 'zh',
          'apikey': _apiKey,
          'src_text': text,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['tgt_text'] != null) {
          final result = data['tgt_text'];
          await _storage.saveTranslation(text, result);
          return result;
        }
      } else {
        print('Translation API Error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('Translation Network Error: $e');
    }
    return text;
  }
  
  // Batch translation for single-line texts (names, ingredients)
  // Do NOT use this for multi-line text like instructions.
  Future<List<String>> translateBatch(List<String> texts) async {
    if (texts.isEmpty) return [];
    
    // 1. Check cache and identify missing items
    final List<String?> results = List.filled(texts.length, null);
    final List<int> missingIndices = [];
    final List<String> missingTexts = [];

    for (int i = 0; i < texts.length; i++) {
      final cached = await _storage.getTranslation(texts[i]);
      if (cached != null) {
        results[i] = cached;
      } else {
        missingIndices.add(i);
        missingTexts.add(texts[i]);
      }
    }

    // If nothing missing, return immediately
    if (missingTexts.isEmpty) {
      return results.cast<String>();
    }

    // 2. Translate missing items via API
    final translatedMissing = await _fetchBatchFromApi(missingTexts);

    // 3. Fill results and save to cache
    for (int i = 0; i < missingTexts.length; i++) {
      String translated;
      if (i < translatedMissing.length) {
        translated = translatedMissing[i];
      } else {
        translated = missingTexts[i]; // Fallback
      }
      
      // Save to cache
      await _storage.saveTranslation(missingTexts[i], translated);
      
      // Fill result
      results[missingIndices[i]] = translated;
    }

    return results.cast<String>();
  }

  Future<List<String>> _fetchBatchFromApi(List<String> texts) async {
    // Join with newlines
    final combined = texts.join('\n');
    
    // If combined is empty (e.g. list of empty strings), return original
    if (combined.trim().isEmpty) return texts;

    try {
      final response = await http.post(
        Uri.parse(_apiUrl),
        body: {
          'from': 'en',
          'to': 'zh',
          'apikey': _apiKey,
          'src_text': combined,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['tgt_text'] != null) {
          final translatedText = data['tgt_text'] as String;
          if (translatedText == combined) return texts;

          final result = translatedText.split('\n');
          if (result.length != texts.length) {
             print('Batch translation mismatch: Sent ${texts.length} lines, got ${result.length} lines.');
             return texts; 
          }
          return result.map((s) => s.trim()).toList();
        }
      }
    } catch (e) {
      print('Batch Translation Network Error: $e');
    }
    
    return texts;
  }
}

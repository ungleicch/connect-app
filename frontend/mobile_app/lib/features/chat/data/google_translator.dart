import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/translator.dart';
import 'html_text.dart';

/// Google Cloud Translation API v2.
///
/// Used only when a key is passed at build time with
/// `--dart-define=TRANSLATE_API_KEY=...`. The key is never stored in the repo.
class GoogleCloudTranslator implements Translator {
  GoogleCloudTranslator({required this.apiKey, http.Client? client})
    : _client = client ?? http.Client();

  final String apiKey;
  final http.Client _client;

  @override
  Future<String?> translate({
    required String text,
    required String targetLanguage,
    String? sourceLanguage,
  }) async {
    final uri = Uri.https('translation.googleapis.com', '/language/translate/v2', {
      'key': apiKey,
    });
    final payload = <String, Object>{
      'q': text,
      'target': targetLanguage,
      'format': 'text',
      if (sourceLanguage != null && sourceLanguage.isNotEmpty)
        'source': sourceLanguage,
    };
    try {
      final response = await _client
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return null;
      final data = decoded['data'];
      if (data is! Map) return null;
      final translations = data['translations'];
      if (translations is! List || translations.isEmpty) return null;
      final first = translations.first;
      if (first is! Map) return null;
      final translated = first['translatedText'];
      if (translated is! String || translated.trim().isEmpty) return null;
      return decodeHtml(translated);
    } on Object {
      return null;
    }
  }
}

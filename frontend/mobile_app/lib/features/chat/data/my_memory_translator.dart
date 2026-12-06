import 'dart:convert';

import 'package:characters/characters.dart';
import 'package:http/http.dart' as http;

import '../domain/translator.dart';
import 'html_text.dart';

/// Free MyMemory endpoint. No key.
///
/// The API accepts about 500 bytes per request, so longer notes are split on
/// character boundaries and joined back together.
class MyMemoryTranslator implements Translator {
  MyMemoryTranslator({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const int maxChunkBytes = 450;

  @override
  Future<String?> translate({
    required String text,
    required String targetLanguage,
    String? sourceLanguage,
  }) async {
    final source = (sourceLanguage == null || sourceLanguage.isEmpty)
        ? 'Autodetect'
        : sourceLanguage;
    final target = targetLanguage.trim().isEmpty ? 'en' : targetLanguage.trim();
    final parts = <String>[];
    for (final chunk in splitForMyMemory(text, maxBytes: maxChunkBytes)) {
      final translated = await _translateChunk(
        chunk: chunk,
        source: source,
        target: target,
      );
      if (translated == null) return null;
      parts.add(translated);
    }
    final joined = parts.join();
    if (joined.trim().isEmpty) return null;
    return joined;
  }

  Future<String?> _translateChunk({
    required String chunk,
    required String source,
    required String target,
  }) async {
    final uri = Uri.https('api.mymemory.translated.net', '/get', {
      'q': chunk,
      'langpair': '$source|$target',
    });
    try {
      final response = await _client.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return null;
      final status = decoded['responseStatus'];
      if (status is num && status != 200) return null;
      final data = decoded['responseData'];
      if (data is! Map) return null;
      final translated = data['translatedText'];
      if (translated is! String || translated.trim().isEmpty) return null;
      if (translated.toUpperCase().contains('MYMEMORY WARNING')) return null;
      return decodeHtml(translated);
    } on Object {
      return null;
    }
  }
}

/// Splits [text] into pieces that stay under [maxBytes] of UTF-8.
List<String> splitForMyMemory(String text, {int maxBytes = 450}) {
  if (text.isEmpty) return const [];
  final chunks = <String>[];
  final buffer = StringBuffer();
  var bytes = 0;
  for (final character in text.characters) {
    final characterBytes = utf8.encode(character).length;
    if (bytes > 0 && bytes + characterBytes > maxBytes) {
      chunks.add(buffer.toString());
      buffer.clear();
      bytes = 0;
    }
    buffer.write(character);
    bytes += characterBytes;
  }
  if (buffer.isNotEmpty) chunks.add(buffer.toString());
  return chunks;
}

import 'package:http/http.dart' as http;

import '../domain/translator.dart';
import 'google_translator.dart';
import 'my_memory_translator.dart';

/// Tries [primary] first and uses [fallback] when that returns nothing.
class FallbackTranslator implements Translator {
  const FallbackTranslator({required this.primary, required this.fallback});

  final Translator primary;
  final Translator fallback;

  @override
  Future<String?> translate({
    required String text,
    required String targetLanguage,
    String? sourceLanguage,
  }) async {
    final first = await primary.translate(
      text: text,
      targetLanguage: targetLanguage,
      sourceLanguage: sourceLanguage,
    );
    if (first != null && first.trim().isNotEmpty) return first;
    return fallback.translate(
      text: text,
      targetLanguage: targetLanguage,
      sourceLanguage: sourceLanguage,
    );
  }
}

/// Google Cloud Translation when [apiKey] is set. MyMemory otherwise.
///
/// No paid service is called unless the app is started with
/// `--dart-define=TRANSLATE_API_KEY=...`.
Translator buildTranslator({String? apiKey, http.Client? client}) {
  final fallback = MyMemoryTranslator(client: client);
  final key = apiKey?.trim() ?? '';
  if (key.isEmpty) return fallback;
  return FallbackTranslator(
    primary: GoogleCloudTranslator(apiKey: key, client: client),
    fallback: fallback,
  );
}

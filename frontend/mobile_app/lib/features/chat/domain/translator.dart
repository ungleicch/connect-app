/// Turns a received message into the reader's language.
///
/// Implementations return null when they cannot translate. Callers leave the
/// original text on screen in that case.
abstract class Translator {
  const Translator();

  Future<String?> translate({
    required String text,
    required String targetLanguage,
    String? sourceLanguage,
  });
}

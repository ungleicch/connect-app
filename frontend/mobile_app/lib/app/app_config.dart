/// Values passed with `--dart-define`. Empty strings mean "not set".
///
/// Keys stay in the environment. They are not written into source or logs.
class AppConfig {
  const AppConfig({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.sessionId,
    required this.userId,
    required this.translateApiKey,
    required this.readerLanguageCode,
  });

  final String supabaseUrl;
  final String supabaseAnonKey;
  final String sessionId;
  final String userId;
  final String translateApiKey;
  final String readerLanguageCode;

  bool get hasSupabase => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  factory AppConfig.fromEnvironment({required String readerLanguageCode}) {
    const url = String.fromEnvironment('SUPABASE_URL');
    const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
    const sessionId = String.fromEnvironment('SESSION_ID');
    const userId = String.fromEnvironment('USER_ID');
    const translateApiKey = String.fromEnvironment('TRANSLATE_API_KEY');
    const language = String.fromEnvironment('READER_LANGUAGE');
    final resolvedLanguage = language.trim().isEmpty
        ? readerLanguageCode.trim()
        : language.trim();
    return AppConfig(
      supabaseUrl: url.trim(),
      supabaseAnonKey: anonKey.trim(),
      sessionId: sessionId.trim(),
      userId: userId.trim(),
      translateApiKey: translateApiKey.trim(),
      readerLanguageCode: resolvedLanguage.isEmpty ? 'en' : resolvedLanguage,
    );
  }
}

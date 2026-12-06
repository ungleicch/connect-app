import 'country_labels.dart';

/// The other person in a match session.
class ChatPartner {
  const ChatPartner({
    required this.userId,
    required this.username,
    required this.countryCode,
  });

  final String userId;
  final String username;
  final String countryCode;

  String get countryName => countryNameFor(countryCode);

  /// Language hint for translation. Null when the country code is unknown.
  String? get sourceLanguageCode => languageForCountry(countryCode);

  String get displayName {
    final name = username.trim();
    return name.isEmpty ? 'Partner' : name;
  }
}

/// One 24-hour match, from the local reader's point of view.
class ChatSession {
  const ChatSession({
    required this.sessionId,
    required this.myUserId,
    required this.partner,
    required this.expiresAt,
    required this.status,
    required this.readerLanguageCode,
  });

  final String sessionId;
  final String myUserId;
  final ChatPartner partner;
  final DateTime expiresAt;
  final String status;

  /// Language the reader wants translations in. ISO 639-1 when possible.
  final String readerLanguageCode;

  static ChatSession demo({
    required DateTime now,
    String readerLanguageCode = 'en',
  }) {
    return ChatSession(
      sessionId: 'demo-session',
      myUserId: 'demo-user-us',
      partner: const ChatPartner(
        userId: 'demo-user-jp',
        username: 'Yuki',
        countryCode: 'JP',
      ),
      expiresAt: now.toUtc().add(const Duration(hours: 24)),
      status: 'active',
      readerLanguageCode: readerLanguageCode,
    );
  }

  ChatSession copyWith({DateTime? expiresAt, String? status}) {
    return ChatSession(
      sessionId: sessionId,
      myUserId: myUserId,
      partner: partner,
      expiresAt: expiresAt ?? this.expiresAt,
      status: status ?? this.status,
      readerLanguageCode: readerLanguageCode,
    );
  }
}

/// Lowercase language code used as the key for per-language translations.
String normalizeLanguageCode(String code) => code.trim().toLowerCase();

/// A row in `messages`, plus its rows in `message_translations`.
///
/// [translations] is keyed by normalized target language. [translatedText]
/// is the older single column and is kept for compatibility. It can hold any
/// language, so reading code should use [translationFor].
class ChatMessage {
  const ChatMessage({
    required this.messageId,
    required this.sessionId,
    required this.senderId,
    required this.originalText,
    required this.sentAt,
    this.translatedText,
    this.translations = const {},
  });

  final String messageId;
  final String sessionId;
  final String senderId;
  final String originalText;
  final String? translatedText;
  final Map<String, String> translations;
  final DateTime sentAt;

  bool isMine(String myUserId) => senderId == myUserId;

  /// The stored translation for [languageCode], or null.
  String? translationFor(String languageCode) {
    final text = translations[normalizeLanguageCode(languageCode)]?.trim();
    if (text == null || text.isEmpty) return null;
    return text;
  }

  ChatMessage copyWith({
    String? translatedText,
    Map<String, String>? translations,
  }) {
    return ChatMessage(
      messageId: messageId,
      sessionId: sessionId,
      senderId: senderId,
      originalText: originalText,
      translatedText: translatedText ?? this.translatedText,
      translations: translations ?? this.translations,
      sentAt: sentAt,
    );
  }

  /// Returns a copy with [text] stored for [languageCode].
  ChatMessage withTranslation(String languageCode, String text) {
    return copyWith(
      translatedText: text,
      translations: {
        ...translations,
        normalizeLanguageCode(languageCode): text,
      },
    );
  }

  factory ChatMessage.fromRow(Map<String, dynamic> row) {
    final sentRaw = row['sent_at'];
    final sentAt = sentRaw == null
        ? DateTime.now().toUtc()
        : DateTime.parse(sentRaw.toString());
    final translated = row['translated_text'];
    final translations = <String, String>{};
    final embedded = row['message_translations'];
    if (embedded is List) {
      for (final item in embedded) {
        if (item is! Map) continue;
        final lang = item['target_lang']?.toString();
        final text = item['translated_text']?.toString();
        if (lang == null || text == null || text.trim().isEmpty) continue;
        translations[normalizeLanguageCode(lang)] = text;
      }
    }
    return ChatMessage(
      messageId: row['message_id'].toString(),
      sessionId: row['session_id'].toString(),
      senderId: row['sender_id'].toString(),
      originalText: (row['original_text'] ?? '').toString(),
      translatedText: translated?.toString(),
      translations: translations,
      sentAt: sentAt,
    );
  }
}

import '../domain/models.dart';

/// Why a send did not land in the thread.
sealed class SendOutcome {
  const SendOutcome();
}

final class SendAccepted extends SendOutcome {
  const SendAccepted({required this.strippedEmoji});

  final bool strippedEmoji;
}

final class SendRejected extends SendOutcome {
  const SendRejected(this.reason);

  final String reason;
}

class ChatRepositoryException implements Exception {
  ChatRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Loads and sends messages for one match session.
///
/// The Supabase implementation talks to the shared project. The in-memory
/// implementation is the default so the chat runs with no credentials.
abstract class ChatRepository {
  ChatSession get session;

  /// False when this repository is the local demo with a scripted partner.
  bool get usesRemoteSession;

  List<ChatMessage> get messages;

  Stream<List<ChatMessage>> watchMessages();

  Future<SendOutcome> send(String rawText);

  /// Stores [translatedText] for [messageId] in [targetLanguage].
  ///
  /// One row is kept per message and language. The legacy
  /// `messages.translated_text` column is also set for compatibility.
  Future<void> saveTranslation({
    required String messageId,
    required String targetLanguage,
    required String translatedText,
  });

  void dispose();
}

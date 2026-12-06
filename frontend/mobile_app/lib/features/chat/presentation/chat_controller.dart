import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/chat_repository.dart';
import '../domain/chat_window.dart';
import '../domain/models.dart';
import '../domain/translator.dart';

/// Thread state for one open chat: messages, the 24-hour window, and which
/// received messages are showing a translation.
class ChatController extends ChangeNotifier {
  ChatController({
    required this.repository,
    required this.translator,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  final ChatRepository repository;
  final Translator translator;
  final DateTime Function() clock;

  final Set<String> _showingTranslation = {};
  final Set<String> _translating = {};
  List<ChatMessage> _messages = [];
  StreamSubscription<List<ChatMessage>>? _subscription;
  String? _banner;
  var sending = false;

  List<ChatMessage> get messages => _messages;

  ChatSession get session => repository.session;

  ChatWindow get window => ChatWindow.evaluate(
    expiresAt: session.expiresAt,
    now: clock(),
    status: session.status,
  );

  void start() {
    _messages = List.of(repository.messages);
    _subscription = repository.watchMessages().listen((next) {
      _messages = next;
      notifyListeners();
    });
  }

  String? takeBanner() {
    final banner = _banner;
    _banner = null;
    return banner;
  }

  String textFor(ChatMessage message) {
    if (_showingTranslation.contains(message.messageId)) {
      final translated = message.translationFor(session.readerLanguageCode);
      if (translated != null) return translated;
    }
    return message.originalText;
  }

  bool isShowingTranslation(String messageId) {
    return _showingTranslation.contains(messageId);
  }

  bool isTranslating(String messageId) => _translating.contains(messageId);

  Future<SendOutcome> send(String rawText) async {
    if (sending) {
      return const SendRejected('Please wait for the previous message.');
    }
    if (!window.canSend) {
      return const SendRejected('This chat has ended.');
    }
    sending = true;
    notifyListeners();
    try {
      return await repository.send(rawText);
    } finally {
      sending = false;
      notifyListeners();
    }
  }

  /// Shows a stored translation, fetches one, or returns to the original text.
  ///
  /// Own messages are ignored. The first successful translation is written
  /// back through the repository, one row per message and language.
  Future<void> toggleTranslation(String messageId) async {
    final message = _find(messageId);
    if (message == null || message.isMine(session.myUserId)) return;
    if (_translating.contains(messageId)) return;

    if (_showingTranslation.contains(messageId)) {
      _showingTranslation.remove(messageId);
      notifyListeners();
      return;
    }

    final stored = message.translationFor(session.readerLanguageCode);
    if (stored != null) {
      _showingTranslation.add(messageId);
      notifyListeners();
      return;
    }

    _translating.add(messageId);
    notifyListeners();
    try {
      final translated = await translator.translate(
        text: message.originalText,
        targetLanguage: session.readerLanguageCode,
        sourceLanguage: session.partner.sourceLanguageCode,
      );
      final cleaned = translated?.trim();
      if (cleaned == null || cleaned.isEmpty) {
        _banner = 'Translation is unavailable right now.';
        return;
      }
      await repository.saveTranslation(
        messageId: messageId,
        targetLanguage: session.readerLanguageCode,
        translatedText: cleaned,
      );
      _showingTranslation.add(messageId);
    } on Object {
      _banner = 'Translation is unavailable right now.';
    } finally {
      _translating.remove(messageId);
      notifyListeners();
    }
  }

  ChatMessage? _find(String messageId) {
    for (final message in _messages) {
      if (message.messageId == messageId) return message;
    }
    return null;
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}

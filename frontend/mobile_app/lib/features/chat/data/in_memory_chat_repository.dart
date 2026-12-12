import 'dart:async';

import '../domain/chat_window.dart';
import '../domain/message_validator.dart';
import '../domain/models.dart';
import '../domain/social_exchange.dart';
import 'chat_repository.dart';

/// Demo session with a scripted partner. No network and no credentials.
class InMemoryChatRepository implements ChatRepository {
  InMemoryChatRepository({
    DateTime Function()? clock,
    ChatSession? session,
    List<ChatMessage>? messages,
    this.autoReply = true,
    this.partnerReplyDelay = const Duration(milliseconds: 700),
    String readerLanguageCode = 'en',
    this.demoTimeControls = false,
  }) : _clock = clock ?? DateTime.now {
    final now = this.now();
    _session =
        session ??
        ChatSession.demo(now: now, readerLanguageCode: readerLanguageCode);
    socialExchange = SocialExchange(session: _session);
    _messages.addAll(messages ?? _seed(_session, now));
  }

  final DateTime Function() _clock;
  final bool demoTimeControls;
  final bool autoReply;
  final Duration partnerReplyDelay;

  late final ChatSession _session;
  late final SocialExchange socialExchange;
  Duration _demoTimeOffset = Duration.zero;
  final List<ChatMessage> _messages = [];
  final StreamController<List<ChatMessage>> _updates =
      StreamController<List<ChatMessage>>.broadcast(sync: true);

  Timer? _replyTimer;
  var _disposed = false;
  var _id = 0;
  var _replyIndex = 0;

  static const List<String> partnerReplies = [
    'こちらこそ、よろしく :)',
    '今日は仕事のあとでコーヒーを飲みました。',
    'あなたの国の食べ物で好きなものは？ ^_^',
  ];

  DateTime now() => _clock().add(_demoTimeOffset);

  void advanceDemoTo(DateTime target) {
    final current = now();
    if (demoTimeControls && current.isBefore(target)) {
      _demoTimeOffset += target.difference(current);
    }
  }

  @override
  ChatSession get session => _session;

  @override
  bool get usesRemoteSession => false;

  @override
  List<ChatMessage> get messages => List.unmodifiable(_messages);

  @override
  Stream<List<ChatMessage>> watchMessages() => _updates.stream;

  @override
  Future<SendOutcome> send(String rawText) async {
    final closed = _rejectIfClosed();
    if (closed != null) return closed;
    final validation = MessageValidator.validate(rawText);
    if (!validation.isValid) {
      return SendRejected(validation.error!);
    }
    _messages.add(
      ChatMessage(
        messageId: _nextMessageId(),
        sessionId: _session.sessionId,
        senderId: _session.myUserId,
        originalText: validation.text!,
        sentAt: now().toUtc(),
      ),
    );
    _emit();
    _scheduleReply();
    return SendAccepted(strippedEmoji: validation.strippedEmoji);
  }

  @override
  Future<void> saveTranslation({
    required String messageId,
    required String targetLanguage,
    required String translatedText,
  }) async {
    final index = _messages.indexWhere(
      (message) => message.messageId == messageId,
    );
    if (index == -1) {
      throw ChatRepositoryException('Message not found.');
    }
    _messages[index] = _messages[index].withTranslation(
      targetLanguage,
      translatedText,
    );
    _emit();
  }

  @override
  void dispose() {
    _disposed = true;
    _replyTimer?.cancel();
    unawaited(_updates.close());
  }

  SendRejected? _rejectIfClosed() {
    final window = ChatWindow.evaluate(
      expiresAt: _session.expiresAt,
      now: now(),
      status: _session.status,
    );
    if (!window.canSend) {
      return const SendRejected('This chat has ended.');
    }
    return null;
  }

  void _scheduleReply() {
    if (!autoReply || _disposed) return;
    _replyTimer?.cancel();
    _replyTimer = Timer(partnerReplyDelay, () {
      if (_disposed) return;
      if (_rejectIfClosed() != null) return;
      final text = partnerReplies[_replyIndex % partnerReplies.length];
      _replyIndex += 1;
      _messages.add(
        ChatMessage(
          messageId: _nextMessageId(),
          sessionId: _session.sessionId,
          senderId: _session.partner.userId,
          originalText: text,
          sentAt: now().toUtc(),
        ),
      );
      _emit();
    });
  }

  void _emit() {
    if (_disposed || _updates.isClosed) return;
    _updates.add(List.unmodifiable(_messages));
  }

  String _nextMessageId() {
    _id += 1;
    return 'local-$_id';
  }

  static List<ChatMessage> _seed(ChatSession session, DateTime now) {
    return [
      ChatMessage(
        messageId: 'seed-1',
        sessionId: session.sessionId,
        senderId: session.partner.userId,
        originalText: 'こんにちは。会えてうれしいです。',
        sentAt: now.toUtc().subtract(const Duration(minutes: 2)),
      ),
      ChatMessage(
        messageId: 'seed-2',
        sessionId: session.sessionId,
        senderId: session.partner.userId,
        originalText: '今日はどんな音楽を聴きましたか？',
        sentAt: now.toUtc().subtract(const Duration(minutes: 1)),
      ),
    ];
  }
}

import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/chat_window.dart';
import '../domain/message_validator.dart';
import '../domain/models.dart';
import 'chat_repository.dart';

/// Live messages for one `match_sessions` row.
///
/// Reads and inserts go through the anon key the app was started with.
/// Realtime is filtered to that `session_id`. This class does not create
/// users, sessions, or sample rows.
class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository({
    required this.client,
    required this.session,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  final SupabaseClient client;
  final DateTime Function() clock;

  @override
  ChatSession session;
  final List<ChatMessage> _messages = [];
  final StreamController<List<ChatMessage>> _updates =
      StreamController<List<ChatMessage>>.broadcast(sync: true);
  RealtimeChannel? _channel;
  var _disposed = false;

  static const _sessionColumns =
      'session_id, user_a_id, user_b_id, expires_at, status';

  static Future<SupabaseChatRepository> open({
    required SupabaseClient client,
    String? sessionId,
    String? userId,
    required String readerLanguageCode,
    DateTime Function()? clock,
  }) async {
    final row = await _loadSession(client, sessionId);
    final userA = row['user_a_id'].toString();
    final userB = row['user_b_id'].toString();
    final myUserId = (userId == null || userId.isEmpty) ? userA : userId;
    final partnerId = myUserId == userA ? userB : userA;
    final partner = await _loadPartner(client, partnerId);
    final expiresRaw = row['expires_at'];
    if (expiresRaw == null) {
      throw ChatRepositoryException('The match session has no end time.');
    }
    final session = ChatSession(
      sessionId: row['session_id'].toString(),
      myUserId: myUserId,
      partner: partner,
      expiresAt: DateTime.parse(expiresRaw.toString()),
      status: (row['status'] ?? '').toString(),
      readerLanguageCode: readerLanguageCode,
    );
    final repository = SupabaseChatRepository(
      client: client,
      session: session,
      clock: clock,
    );
    await repository._loadMessages();
    repository._subscribe();
    return repository;
  }

  @override
  bool get usesRemoteSession => true;

  @override
  List<ChatMessage> get messages => List.unmodifiable(_messages);

  @override
  Stream<List<ChatMessage>> watchMessages() => _updates.stream;

  @override
  Future<SendOutcome> send(String rawText) async {
    if (_rejectIfClosed() != null) {
      return const SendRejected('This chat has ended.');
    }
    final validation = MessageValidator.validate(rawText);
    if (!validation.isValid) {
      return SendRejected(validation.error!);
    }
    try {
      await _refreshWindow();
    } on Object {
      // The insert below still has to pass the database trigger.
    }
    if (_rejectIfClosed() != null) {
      return const SendRejected('This chat has ended.');
    }
    try {
      final row = await client
          .from('messages')
          .insert({
            'session_id': session.sessionId,
            'sender_id': session.myUserId,
            'original_text': validation.text,
          })
          .select()
          .single();
      _upsert(ChatMessage.fromRow(row));
      return SendAccepted(strippedEmoji: validation.strippedEmoji);
    } on PostgrestException catch (error) {
      final detail = error.message.toLowerCase();
      if (detail.contains('expired') ||
          detail.contains('not active') ||
          detail.contains('chat window')) {
        return const SendRejected('This chat has ended.');
      }
      return const SendRejected('The message could not be sent.');
    } on Object {
      return const SendRejected('The message could not be sent.');
    }
  }

  @override
  Future<void> saveTranslation({
    required String messageId,
    required String translatedText,
  }) async {
    final index = _messages.indexWhere((message) => message.messageId == messageId);
    if (index == -1) {
      throw ChatRepositoryException('Message not found.');
    }
    try {
      final row = await client
          .from('messages')
          .update({'translated_text': translatedText})
          .eq('message_id', messageId)
          .select()
          .single();
      _upsert(ChatMessage.fromRow(row));
    } on Object {
      _upsert(_messages[index].copyWith(translatedText: translatedText));
    }
  }

  @override
  void dispose() {
    _disposed = true;
    final channel = _channel;
    _channel = null;
    if (channel != null) {
      unawaited(_removeChannel(channel));
    }
    if (!_updates.isClosed) {
      unawaited(_updates.close());
    }
  }

  Future<void> _removeChannel(RealtimeChannel channel) async {
    try {
      await client.removeChannel(channel);
    } on Object {
      // The screen is already going away.
    }
  }

  Future<void> _loadMessages() async {
    final rows = await client
        .from('messages')
        .select(
          'message_id, session_id, sender_id, original_text, translated_text, sent_at',
        )
        .eq('session_id', session.sessionId)
        .order('sent_at', ascending: true);
    _messages
      ..clear()
      ..addAll(rows.map(ChatMessage.fromRow));
    _emit();
  }

  void _subscribe() {
    _channel = client
        .channel('uc3-messages-${session.sessionId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'session_id',
            value: session.sessionId,
          ),
          callback: _onRemoteChange,
        )
        .subscribe();
  }

  void _onRemoteChange(PostgresChangePayload payload) {
    if (_disposed || payload.eventType == PostgresChangeEvent.delete) return;
    final record = payload.newRecord;
    if (record.isEmpty) return;
    try {
      final message = ChatMessage.fromRow(record);
      if (message.sessionId != session.sessionId) return;
      _upsert(message);
    } on Object {
      // Ignore a payload that is missing columns.
    }
  }

  Future<void> _refreshWindow() async {
    final row = await client
        .from('match_sessions')
        .select('status, expires_at')
        .eq('session_id', session.sessionId)
        .maybeSingle();
    if (row == null) return;
    final expiresRaw = row['expires_at'];
    session = session.copyWith(
      status: (row['status'] ?? '').toString(),
      expiresAt: expiresRaw == null
          ? session.expiresAt
          : DateTime.parse(expiresRaw.toString()),
    );
  }

  SendRejected? _rejectIfClosed() {
    final window = ChatWindow.evaluate(
      expiresAt: session.expiresAt,
      now: clock(),
      status: session.status,
    );
    if (!window.canSend) {
      return const SendRejected('This chat has ended.');
    }
    return null;
  }

  void _upsert(ChatMessage message) {
    final index = _messages.indexWhere(
      (existing) => existing.messageId == message.messageId,
    );
    if (index == -1) {
      _messages.add(message);
      _messages.sort((a, b) => a.sentAt.compareTo(b.sentAt));
    } else {
      _messages[index] = message;
    }
    _emit();
  }

  void _emit() {
    if (_disposed || _updates.isClosed) return;
    _updates.add(List.unmodifiable(_messages));
  }

  static Future<Map<String, dynamic>> _loadSession(
    SupabaseClient client,
    String? sessionId,
  ) async {
    if (sessionId != null && sessionId.isNotEmpty) {
      final row = await client
          .from('match_sessions')
          .select(_sessionColumns)
          .eq('session_id', sessionId)
          .maybeSingle();
      if (row == null) {
        throw ChatRepositoryException(
          'No match session was found for SESSION_ID.',
        );
      }
      return row;
    }
    final rows = await client
        .from('match_sessions')
        .select(_sessionColumns)
        .eq('status', 'active')
        .order('expires_at', ascending: false)
        .limit(1);
    if (rows.isEmpty) {
      throw ChatRepositoryException('No active match session was found.');
    }
    return rows.first;
  }

  static Future<ChatPartner> _loadPartner(
    SupabaseClient client,
    String partnerId,
  ) async {
    try {
      final row = await client
          .from('users')
          .select('user_id, username, country_code')
          .eq('user_id', partnerId)
          .maybeSingle();
      if (row == null) {
        return ChatPartner(
          userId: partnerId,
          username: 'Partner',
          countryCode: '',
        );
      }
      return ChatPartner(
        userId: (row['user_id'] ?? partnerId).toString(),
        username: (row['username'] ?? 'Partner').toString(),
        countryCode: (row['country_code'] ?? '').toString(),
      );
    } on Object {
      return ChatPartner(
        userId: partnerId,
        username: 'Partner',
        countryCode: '',
      );
    }
  }
}

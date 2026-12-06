import 'package:connect/features/chat/data/chat_repository.dart';
import 'package:connect/features/chat/data/in_memory_chat_repository.dart';
import 'package:connect/features/chat/domain/chat_window.dart';
import 'package:connect/features/chat/domain/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final opensAt = DateTime.utc(2026, 12, 5, 12);

  ChatWindow at(DateTime now, {String status = 'active', DateTime? expiresAt}) {
    return ChatWindow.evaluate(
      expiresAt: expiresAt ?? opensAt.add(const Duration(hours: 24)),
      now: now,
      status: status,
    );
  }

  test('counts down a full 24-hour window', () {
    final window = at(opensAt);
    expect(window.canSend, isTrue);
    expect(window.isExpired, isFalse);
    expect(window.showWarning, isFalse);
    expect(window.remaining, const Duration(hours: 24));
    expect(window.countdownLabel, '24:00:00');
  });

  test('warns only once less than an hour remains', () {
    final exactHour = at(opensAt, expiresAt: opensAt.add(const Duration(hours: 1)));
    expect(exactHour.showWarning, isFalse);
    expect(exactHour.canSend, isTrue);
    expect(exactHour.countdownLabel, '01:00:00');

    final warning = at(
      opensAt,
      expiresAt: opensAt.add(const Duration(minutes: 59, seconds: 59)),
    );
    expect(warning.showWarning, isTrue);
    expect(warning.countdownLabel, '00:59:59');
  });

  test('ends at expires_at and when the session is not active', () {
    final ended = at(opensAt, expiresAt: opensAt);
    expect(ended.isExpired, isTrue);
    expect(ended.canSend, isFalse);
    expect(ended.showWarning, isFalse);
    expect(ended.countdownLabel, 'Ended');

    final later = at(
      opensAt.add(const Duration(seconds: 1)),
      expiresAt: opensAt,
    );
    expect(later.isExpired, isTrue);
    expect(later.countdownLabel, 'Ended');

    final closed = at(opensAt, status: 'closed');
    expect(closed.isExpired, isFalse);
    expect(closed.isActive, isFalse);
    expect(closed.canSend, isFalse);
    expect(closed.countdownLabel, 'Ended');
  });

  test('the repository refuses sends after the window or status closes', () async {
    var now = opensAt;
    final open = InMemoryChatRepository(
      clock: () => now,
      autoReply: false,
      messages: const [],
    );
    addTearDown(open.dispose);

    final accepted = await open.send('  hello :)  ');
    expect(accepted, isA<SendAccepted>());
    expect(open.messages.single.originalText, 'hello :)');

    now = open.session.expiresAt;
    final expired = await open.send('too late');
    expect(expired, isA<SendRejected>());
    expect((expired as SendRejected).reason, 'This chat has ended.');
    expect(open.messages, hasLength(1));

    final closed = InMemoryChatRepository(
      clock: () => opensAt,
      autoReply: false,
      messages: const [],
      session: ChatSession.demo(now: opensAt).copyWith(status: 'closed'),
    );
    addTearDown(closed.dispose);
    final rejected = await closed.send('hi');
    expect(rejected, isA<SendRejected>());
    expect(closed.messages, isEmpty);
  });
}

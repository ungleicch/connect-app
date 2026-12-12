import 'package:connect/features/chat/domain/models.dart';
import 'package:connect/features/chat/domain/social_exchange.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('consent and mutual reveal respect the session and both time bounds', () {
    final session = ChatSession.demo(now: DateTime.utc(2026, 12, 11));
    final exchange = SocialExchange(session: session);
    final chatEnd = session.expiresAt;
    final sharingEnd = chatEnd.add(const Duration(hours: 24));

    bool consent(String userId, String handle, DateTime now) =>
        exchange.consent(userId: userId, handle: handle, now: now);

    final me = session.myUserId;
    final partner = session.partner.userId;
    expect(
      consent(me, '@me', chatEnd.subtract(const Duration(seconds: 1))),
      isFalse,
    );
    expect(consent('outsider', '@other', chatEnd), isFalse);
    expect(consent(me, '   ', chatEnd), isFalse);

    expect(consent(me, ' @me ', chatEnd), isTrue);
    expect(exchange.visibleHandleFor(me, chatEnd), isNull);
    expect(exchange.visibleHandleFor(partner, chatEnd), isNull);

    expect(consent(partner, '@partner', chatEnd), isTrue);
    final justBeforeEnd = sharingEnd.subtract(const Duration(seconds: 1));
    expect(exchange.visibleHandleFor(me, justBeforeEnd), '@partner');
    expect(exchange.visibleHandleFor(partner, justBeforeEnd), '@me');
    expect(exchange.visibleHandleFor('outsider', justBeforeEnd), isNull);
    expect(exchange.visibleHandleFor(me, sharingEnd), isNull);
    expect(exchange.visibleHandleFor(partner, sharingEnd), isNull);
    expect(consent(partner, '@late', sharingEnd), isFalse);

    final unanswered = SocialExchange(session: session);
    expect(
      unanswered.consent(userId: partner, handle: '@late', now: sharingEnd),
      isFalse,
    );
  });
}

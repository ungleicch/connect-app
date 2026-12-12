import 'models.dart';

/// Mutual, session-scoped opt-in for the 24 hours after chat expires.
class SocialExchange {
  SocialExchange({required this.session});

  static const duration = Duration(hours: 24);

  final ChatSession session;
  final Map<String, String> _consents = {};

  DateTime get expiresAt => session.expiresAt.add(duration);

  bool isOpen(DateTime now) =>
      !now.isBefore(session.expiresAt) && now.isBefore(expiresAt);

  bool hasConsented(String userId) => _consents.containsKey(userId);

  bool consent({
    required String userId,
    required String handle,
    required DateTime now,
  }) {
    final value = handle.trim();
    if (!isOpen(now) ||
        (userId != session.myUserId && userId != session.partner.userId) ||
        hasConsented(userId) ||
        value.isEmpty ||
        value.length > 64) {
      return false;
    }
    _consents[userId] = value;
    return true;
  }

  String? visibleHandleFor(String userId, DateTime now) {
    if (!isOpen(now) || !hasConsented(userId)) return null;
    if (userId == session.myUserId) return _consents[session.partner.userId];
    if (userId == session.partner.userId) return _consents[session.myUserId];
    return null;
  }
}

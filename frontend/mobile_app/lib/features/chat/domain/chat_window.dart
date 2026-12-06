/// Whether a match session still accepts messages.
///
/// The window is open while `status` is `active` and [now] is strictly before
/// [expiresAt]. The clock is injected so tests can freeze time.
class ChatWindow {
  const ChatWindow({
    required this.expiresAt,
    required this.now,
    required this.status,
    required this.remaining,
    required this.isExpired,
    required this.isActive,
  });

  final DateTime expiresAt;
  final DateTime now;
  final String status;
  final Duration remaining;
  final bool isExpired;
  final bool isActive;

  static const Duration warningThreshold = Duration(hours: 1);

  bool get canSend => isActive && !isExpired;

  /// True in the last hour, while the chat is still open.
  bool get showWarning => canSend && remaining < warningThreshold;

  String get countdownLabel {
    if (!canSend) return 'Ended';
    final hours = remaining.inHours;
    final minutes = remaining.inMinutes.remainder(60);
    final seconds = remaining.inSeconds.remainder(60);
    return '${_two(hours)}:${_two(minutes)}:${_two(seconds)}';
  }

  static ChatWindow evaluate({
    required DateTime expiresAt,
    required DateTime now,
    required String status,
  }) {
    final expired = !now.isBefore(expiresAt);
    final remaining = expired ? Duration.zero : expiresAt.difference(now);
    return ChatWindow(
      expiresAt: expiresAt,
      now: now,
      status: status,
      remaining: remaining,
      isExpired: expired,
      isActive: status == 'active',
    );
  }

  static String _two(int value) => value.toString().padLeft(2, '0');
}

import '../../chat/domain/country_labels.dart';

/// Partner details displayed in a UC2 match notification.
class MatchedPartnerProfile {
  const MatchedPartnerProfile({
    required this.userId,
    required this.username,
    required this.countryCode,
    this.avatarPresetId,
    this.favoriteBook,
    this.favoriteSong,
    this.favoriteMovie,
  });

  final String userId;
  final String username;
  final String countryCode;
  final String? avatarPresetId;
  final String? favoriteBook;
  final String? favoriteSong;
  final String? favoriteMovie;

  String get normalizedCountryCode => countryCode.trim().toUpperCase();

  String get countryName => countryNameFor(normalizedCountryCode);

  String get displayName {
    final trimmed = username.trim();
    return trimmed.isEmpty ? 'Global Partner' : trimmed;
  }

  /// Friendly label for the preset avatar ID (e.g. "avatar_fox" -> "Fox").
  String get avatarLabel {
    final raw = (avatarPresetId ?? '').trim();
    if (raw.isEmpty) return 'Classic Avatar';
    final cleaned = raw.replaceFirst(RegExp(r'^avatar_'), '');
    if (cleaned.isEmpty) return 'Classic Avatar';
    return cleaned[0].toUpperCase() + cleaned.substring(1);
  }

  bool get hasTastes =>
      (favoriteBook ?? '').trim().isNotEmpty ||
          (favoriteSong ?? '').trim().isNotEmpty ||
          (favoriteMovie ?? '').trim().isNotEmpty;
}

/// Active 24-hour match payload returned by `get_active_match_notification`.
class DailyMatchNotification {
  const DailyMatchNotification({
    required this.sessionId,
    required this.matchedAt,
    required this.expiresAt,
    required this.status,
    required this.isThemeMatch,
    required this.partner,
  });

  final String sessionId;
  final DateTime matchedAt;
  final DateTime expiresAt;
  final String status;
  final bool isThemeMatch;
  final MatchedPartnerProfile partner;

  bool isActiveAt(DateTime now) =>
      status == 'active' && expiresAt.isAfter(now.toUtc());

  Duration remainingAt(DateTime now) {
    final diff = expiresAt.difference(now.toUtc());
    return diff.isNegative ? Duration.zero : diff;
  }

  factory DailyMatchNotification.fromRpcRow(Map<String, dynamic> row) {
    return DailyMatchNotification(
      sessionId: row['session_id'].toString(),
      matchedAt: DateTime.parse(row['matched_at'].toString()).toUtc(),
      expiresAt: DateTime.parse(row['expires_at'].toString()).toUtc(),
      status: (row['status'] ?? 'active').toString(),
      isThemeMatch: row['is_theme_match'] == true,
      partner: MatchedPartnerProfile(
        userId: row['partner_user_id'].toString(),
        username: (row['partner_username'] ?? '').toString(),
        countryCode: (row['partner_country_code'] ?? '').toString().trim(),
        avatarPresetId: row['avatar_preset_id']?.toString(),
        favoriteBook: row['favorite_book']?.toString(),
        favoriteSong: row['favorite_song']?.toString(),
        favoriteMovie: row['favorite_movie']?.toString(),
      ),
    );
  }
}
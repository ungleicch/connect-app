/// UC1: anonymous registration and taste onboarding.
///
/// A new user gives no email, real name, or password. They confirm the country
/// we detect from their IP address (or choose another), pick one of eight
/// personality avatars, and may add a favorite book, song, and movie.
///
/// There is no display name to type. Matches see the avatar title, for example
/// "Optimist", next to the user's country.
library;

/// One of the eight preset avatars. [id] is stored in
/// `user_profiles.avatar_preset_id`. Custom pictures are not allowed.
class AvatarPreset {
  const AvatarPreset({
    required this.id,
    required this.title,
    required this.description,
  });

  final String id;

  /// Shown to matches as the user's name, for example `Optimist`.
  final String title;

  /// One line shown when the avatar is selected.
  final String description;
}

const List<AvatarPreset> avatarPresets = [
  AvatarPreset(
    id: 'avatar_explorer',
    title: 'Explorer',
    description: 'Always up for something new.',
  ),
  AvatarPreset(
    id: 'avatar_dreamer',
    title: 'Dreamer',
    description: 'Imaginative, with big ideas.',
  ),
  AvatarPreset(
    id: 'avatar_thinker',
    title: 'Thinker',
    description: 'Curious and loves a deep conversation.',
  ),
  AvatarPreset(
    id: 'avatar_listener',
    title: 'Listener',
    description: 'Warm, patient, and a great listener.',
  ),
  AvatarPreset(
    id: 'avatar_optimist',
    title: 'Optimist',
    description: 'Sees the bright side of things.',
  ),
  AvatarPreset(
    id: 'avatar_calm',
    title: 'Calm',
    description: 'Easygoing and relaxed.',
  ),
  AvatarPreset(
    id: 'avatar_grower',
    title: 'Grower',
    description: 'Always learning and improving.',
  ),
  AvatarPreset(
    id: 'avatar_maker',
    title: 'Maker',
    description: 'Creative and loves to build things.',
  ),
];

AvatarPreset? avatarById(String id) {
  for (final preset in avatarPresets) {
    if (preset.id == id) return preset;
  }
  return null;
}

/// Optional favorites have the same limit so one long entry cannot fill a row.
const int maxTasteLength = 80;

/// What the user chose during onboarding, before it is saved.
class RegistrationDraft {
  const RegistrationDraft({
    required this.countryCode,
    required this.avatarId,
    this.favoriteBook,
    this.favoriteSong,
    this.favoriteMovie,
  });

  final String countryCode;
  final String avatarId;
  final String? favoriteBook;
  final String? favoriteSong;
  final String? favoriteMovie;

  /// Trims each taste and turns blanks into null, since tastes are optional.
  static String? cleanTaste(String? raw) {
    final text = raw?.trim() ?? '';
    if (text.isEmpty) return null;
    return text.length > maxTasteLength
        ? text.substring(0, maxTasteLength)
        : text;
  }
}

/// A saved user.
///
/// [accountHandle] is the unique value stored in `users.username`. It is never
/// shown. Other users see [displayName], which is the avatar title.
class RegisteredUser {
  const RegisteredUser({
    required this.userId,
    required this.accountHandle,
    required this.countryCode,
    required this.avatarId,
    this.favoriteBook,
    this.favoriteSong,
    this.favoriteMovie,
  });

  final String userId;
  final String accountHandle;
  final String countryCode;
  final String avatarId;
  final String? favoriteBook;
  final String? favoriteSong;
  final String? favoriteMovie;

  String get displayName => avatarById(avatarId)?.title ?? 'Connect user';
}

class RegistrationException implements Exception {
  RegistrationException(this.message);

  final String message;

  @override
  String toString() => message;
}

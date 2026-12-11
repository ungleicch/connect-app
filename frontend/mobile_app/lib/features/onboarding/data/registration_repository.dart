import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/registration.dart';

/// Saves a new anonymous user and their profile (491A-35, 37, 38).
abstract class RegistrationRepository {
  /// True when users are written to the shared Supabase project.
  bool get usesRemote;

  Future<RegisteredUser> register(RegistrationDraft draft);
}

/// Hidden unique handle for `users.username`, for example `optimist_4821`.
/// Users never type or see it. Matches see the avatar title instead.
String generateAccountHandle(String avatarId, Random random) {
  final base = avatarId.replaceFirst('avatar_', '');
  final digits = random.nextInt(900000) + 100000;
  return '${base}_$digits';
}

/// Random device secret. Anonymous users have no password, but
/// `users.password_hash` is required, so we store this placeholder instead.
/// TODO(team): replace with Supabase anonymous auth (`signInAnonymously`).
String generateDeviceSecret(Random random) {
  const chars = 'abcdef0123456789';
  final secret = List.generate(32, (_) => chars[random.nextInt(chars.length)]);
  return 'anon:${secret.join()}';
}

RegisteredUser _userFrom(
  RegistrationDraft draft, {
  required String userId,
  required String handle,
}) {
  return RegisteredUser(
    userId: userId,
    accountHandle: handle,
    countryCode: draft.countryCode,
    avatarId: draft.avatarId,
    favoriteBook: draft.favoriteBook,
    favoriteSong: draft.favoriteSong,
    favoriteMovie: draft.favoriteMovie,
  );
}

/// Keeps the registration on the device. Used when Supabase is not configured.
class InMemoryRegistrationRepository implements RegistrationRepository {
  InMemoryRegistrationRepository({Random? random})
    : _random = random ?? Random();

  final Random _random;
  final List<RegisteredUser> users = [];

  @override
  bool get usesRemote => false;

  @override
  Future<RegisteredUser> register(RegistrationDraft draft) async {
    final user = _userFrom(
      draft,
      userId: 'local-${users.length + 1}',
      handle: generateAccountHandle(draft.avatarId, _random),
    );
    users.add(user);
    return user;
  }
}

/// Writes to `users` and `user_profiles` in the shared project.
///
/// New users rely on the table defaults `is_active = true` and
/// `is_paused = false`, which put them in the daily matching pool.
class SupabaseRegistrationRepository implements RegistrationRepository {
  SupabaseRegistrationRepository({required this.client, Random? random})
    : _random = random ?? Random.secure();

  final SupabaseClient client;
  final Random _random;

  @override
  bool get usesRemote => true;

  @override
  Future<RegisteredUser> register(RegistrationDraft draft) async {
    final userRow = await _insertUser(draft);
    final userId = userRow['user_id'];

    try {
      await client.from('user_profiles').insert({
        'user_id': userId,
        'avatar_preset_id': draft.avatarId,
        'favorite_book': draft.favoriteBook,
        'favorite_song': draft.favoriteSong,
        'favorite_movie': draft.favoriteMovie,
      });
    } on PostgrestException catch (error) {
      throw RegistrationException(
        'Your account was created, but the profile was not saved: ${error.message}',
      );
    }

    return _userFrom(
      draft,
      userId: userId.toString(),
      handle: userRow['username'].toString(),
    );
  }

  /// Retries with a new handle in the rare case the random one is taken.
  Future<Map<String, dynamic>> _insertUser(RegistrationDraft draft) async {
    PostgrestException? lastError;
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        return await client
            .from('users')
            .insert({
              'username': generateAccountHandle(draft.avatarId, _random),
              'password_hash': generateDeviceSecret(_random),
              'country_code': draft.countryCode,
            })
            .select('user_id, username')
            .single();
      } on PostgrestException catch (error) {
        lastError = error;
        // 23505 is Postgres "unique violation". Anything else will not be
        // fixed by trying a different handle.
        if (error.code != '23505') break;
      }
    }
    throw RegistrationException(
      'Could not create your account: ${lastError?.message ?? 'unknown error'}',
    );
  }
}

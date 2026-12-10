import '../domain/match_models.dart';
import 'matching_repository.dart';

class InMemoryMatchingRepository implements MatchingRepository {
  InMemoryMatchingRepository({DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  int _matchIndex = 0;

  static const List<MatchedPartnerProfile> _demoPartners = [
    MatchedPartnerProfile(
      userId: 'demo-user-jp',
      username: 'Yuki',
      countryCode: 'JP',
      avatarPresetId: 'avatar_fox',
      favoriteBook: 'Kafka on the Shore',
      favoriteSong: 'Plastic Love',
      favoriteMovie: 'Spirited Away',
    ),
    MatchedPartnerProfile(
      userId: 'demo-user-br',
      username: 'Lucas',
      countryCode: 'BR',
      avatarPresetId: 'avatar_owl',
      favoriteBook: 'The Alchemist',
      favoriteSong: 'Garota de Ipanema',
      favoriteMovie: 'City of God',
    ),
    MatchedPartnerProfile(
      userId: 'demo-user-kr',
      username: 'Minji',
      countryCode: 'KR',
      avatarPresetId: 'avatar_cat',
      favoriteBook: 'Pachinko',
      favoriteSong: 'Spring Day',
      favoriteMovie: 'Parasite',
    ),
  ];

  @override
  bool get usesRemoteBackend => false;

  @override
  Future<DailyMatchNotification?> fetchActiveMatch(String userId) async {
    final now = _clock().toUtc();
    final partner = _demoPartners[_matchIndex % _demoPartners.length];
    return DailyMatchNotification(
      sessionId: 'demo-session-${_matchIndex + 1}',
      matchedAt: now,
      expiresAt: now.add(const Duration(hours: 24)),
      status: 'active',
      isThemeMatch: false,
      partner: partner,
    );
  }

  @override
  Future<int> runDailyMatching() async {
    _matchIndex = (_matchIndex + 1) % _demoPartners.length;
    return 1;
  }
}
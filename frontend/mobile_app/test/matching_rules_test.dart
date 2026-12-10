import 'package:connect/features/matching/domain/match_models.dart';
import 'package:connect/features/matching/domain/matching_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const engine = DailyMatchingEngine();

  group('DailyMatchingEngine', () {
    test('skips inactive, paused, and already-matched users', () {
      const candidates = [
        MatchCandidate(
          userId: '1',
          countryCode: 'US',
          isActive: true,
          isPaused: false,
        ),
        MatchCandidate(
          userId: '2',
          countryCode: 'JP',
          isActive: false,
          isPaused: false,
        ),
        MatchCandidate(
          userId: '3',
          countryCode: 'KR',
          isActive: true,
          isPaused: true,
        ),
        MatchCandidate(
          userId: '4',
          countryCode: 'BR',
          isActive: true,
          isPaused: false,
          hasActiveSession: true,
        ),
        MatchCandidate(
          userId: '5',
          countryCode: 'DE',
          isActive: true,
          isPaused: false,
        ),
      ];

      final pairs = engine.pairEligibleUsers(candidates: candidates);

      expect(pairs, hasLength(1));
      expect(pairs.first.userAId, '1');
      expect(pairs.first.userBId, '5');
      expect(pairs.first.isCrossCountry, isTrue);
    });

    test('prioritizes cross-country matches over same-country matches', () {
      const candidates = [
        MatchCandidate(
          userId: '1',
          countryCode: 'US ',
          isActive: true,
          isPaused: false,
        ),
        MatchCandidate(
          userId: '2',
          countryCode: 'US',
          isActive: true,
          isPaused: false,
        ),
        MatchCandidate(
          userId: '3',
          countryCode: 'JP',
          isActive: true,
          isPaused: false,
        ),
      ];

      final pairs = engine.pairEligibleUsers(candidates: candidates);

      expect(pairs, hasLength(1));
      expect(pairs.first.userAId, '1');
      expect(pairs.first.userBId, '3');
      expect(pairs.first.isCrossCountry, isTrue);
    });

    test('never pairs users who have blocked each other', () {
      const candidates = [
        MatchCandidate(
          userId: '1',
          countryCode: 'US',
          isActive: true,
          isPaused: false,
        ),
        MatchCandidate(
          userId: '2',
          countryCode: 'JP',
          isActive: true,
          isPaused: false,
        ),
        MatchCandidate(
          userId: '3',
          countryCode: 'BR',
          isActive: true,
          isPaused: false,
        ),
      ];
      const blocks = [
        BlockedPair(blockerId: '2', blockedUserId: '1'),
      ];

      final pairs = engine.pairEligibleUsers(
        candidates: candidates,
        blocks: blocks,
      );

      expect(pairs, hasLength(1));
      expect(pairs.first.userAId, '1');
      expect(pairs.first.userBId, '3');
    });
  });

  group('DailyMatchNotification', () {
    test('parses Supabase RPC row and trims padded country codes', () {
      final now = DateTime.utc(2026, 12, 10, 8, 0);
      final notification = DailyMatchNotification.fromRpcRow({
        'session_id': 21,
        'matched_at': '2026-12-10T07:45:00Z',
        'expires_at': '2026-12-11T07:45:00Z',
        'status': 'active',
        'is_theme_match': false,
        'partner_user_id': 36,
        'partner_username': 'Yuki',
        'partner_country_code': 'JP   ',
        'avatar_preset_id': 'avatar_fox',
        'favorite_book': 'Kafka on the Shore',
        'favorite_song': 'Plastic Love',
        'favorite_movie': 'Spirited Away',
      });

      expect(notification.sessionId, '21');
      expect(notification.isActiveAt(now), isTrue);
      expect(notification.partner.normalizedCountryCode, 'JP');
      expect(notification.partner.avatarLabel, 'Fox');
      expect(notification.partner.hasTastes, isTrue);
    });
  });
}
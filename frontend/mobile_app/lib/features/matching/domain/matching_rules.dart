/// A user evaluated for the daily matching pool.
class MatchCandidate {
  const MatchCandidate({
    required this.userId,
    required this.countryCode,
    required this.isActive,
    required this.isPaused,
    this.hasActiveSession = false,
  });

  final String userId;
  final String countryCode;
  final bool isActive;
  final bool isPaused;
  final bool hasActiveSession;

  String get normalizedCountry => countryCode.trim().toUpperCase();

  bool get isEligible => isActive && !isPaused && !hasActiveSession;
}

/// Directed block relationship from `user_blocks`.
class BlockedPair {
  const BlockedPair({required this.blockerId, required this.blockedUserId});

  final String blockerId;
  final String blockedUserId;

  bool blocks(String a, String b) =>
      (blockerId == a && blockedUserId == b) ||
          (blockerId == b && blockedUserId == a);
}

/// Resulting 24-hour pairing produced by the matching engine.
class MatchPair {
  const MatchPair({
    required this.userAId,
    required this.userBId,
    required this.isCrossCountry,
  });

  final String userAId;
  final String userBId;
  final bool isCrossCountry;
}

/// Pure Dart mirror of the UC2 SQL matching rules for deterministic unit testing.
class DailyMatchingEngine {
  const DailyMatchingEngine();

  List<MatchPair> pairEligibleUsers({
    required List<MatchCandidate> candidates,
    List<BlockedPair> blocks = const [],
  }) {
    final pool = candidates.where((c) => c.isEligible).toList();
    final matched = <String>{};
    final pairs = <MatchPair>[];

    for (var i = 0; i < pool.length; i++) {
      final userA = pool[i];
      if (matched.contains(userA.userId)) continue;

      MatchCandidate? bestPartner;
      var bestIsCrossCountry = false;

      for (var j = i + 1; j < pool.length; j++) {
        final candidate = pool[j];
        if (matched.contains(candidate.userId)) continue;
        if (_isBlocked(userA.userId, candidate.userId, blocks)) continue;

        final crossCountry =
            userA.normalizedCountry.isNotEmpty &&
                candidate.normalizedCountry.isNotEmpty &&
                userA.normalizedCountry != candidate.normalizedCountry;

        if (crossCountry) {
          bestPartner = candidate;
          bestIsCrossCountry = true;
          break;
        }
        bestPartner ??= candidate;
      }

      if (bestPartner != null) {
        matched.add(userA.userId);
        matched.add(bestPartner.userId);
        pairs.add(
          MatchPair(
            userAId: userA.userId,
            userBId: bestPartner.userId,
            isCrossCountry: bestIsCrossCountry,
          ),
        );
      }
    }

    return pairs;
  }

  bool _isBlocked(String a, String b, List<BlockedPair> blocks) {
    for (final block in blocks) {
      if (block.blocks(a, b)) return true;
    }
    return false;
  }
}
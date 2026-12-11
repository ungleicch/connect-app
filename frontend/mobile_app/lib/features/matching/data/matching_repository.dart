
import '../domain/match_models.dart';

class MatchingRepositoryException implements Exception {
  const MatchingRepositoryException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Contract for UC2 daily matching and match notification retrieval.
abstract class MatchingRepository {
  bool get usesRemoteBackend;

  /// Fetches the active 24-hour match notification for [userId], or null if none exists.
  Future<DailyMatchNotification?> fetchActiveMatch(String userId);

  /// Runs the daily matching engine and returns how many new pairs were created.
  Future<int> runDailyMatching();
}
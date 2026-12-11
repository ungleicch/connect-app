import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/match_models.dart';
import 'matching_repository.dart';

class SupabaseMatchingRepository implements MatchingRepository {
  SupabaseMatchingRepository({required SupabaseClient client})
      : _client = client;

  final SupabaseClient _client;

  @override
  bool get usesRemoteBackend => true;

  @override
  Future<DailyMatchNotification?> fetchActiveMatch(String userId) async {
    final parsedId = int.tryParse(userId.trim());
    if (parsedId == null) {
      throw const MatchingRepositoryException(
        'User ID must be a valid integer to load a Supabase match.',
      );
    }

    try {
      final response = await _client.rpc(
        'get_active_match_notification',
        params: {'p_user_id': parsedId},
      );

      if (response is List && response.isNotEmpty) {
        final first = Map<String, dynamic>.from(response.first as Map);
        return DailyMatchNotification.fromRpcRow(first);
      }
      return null;
    } on PostgrestException catch (error) {
      throw MatchingRepositoryException(
        'Failed to load match notification: ${error.message}',
      );
    }
  }

  @override
  Future<int> runDailyMatching() async {
    try {
      final response = await _client.rpc('run_daily_matching');
      if (response is List) {
        return response.length;
      }
      return 0;
    } on PostgrestException catch (error) {
      throw MatchingRepositoryException(
        'Failed to run daily matching: ${error.message}',
      );
    }
  }
}